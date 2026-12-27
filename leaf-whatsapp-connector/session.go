package main

import (
	"fmt"
	"log"
	"sync"
	"time"

	"github.com/livekit/server-sdk-go/v2"
	lkmedia "github.com/livekit/server-sdk-go/v2/pkg/media"
	"github.com/pion/interceptor"
	"github.com/pion/webrtc/v4"
	"gopkg.in/hraban/opus.v2"
)

const (
	sampleRate     = 48000
	opusChannels   = 2
	frameSamples   = 960
	opusPayloadMax = 4000
)

type callSession struct {
	id         string
	callID     string
	roomName   string
	sdpAnswer  string
	pc         *webrtc.PeerConnection
	metaTrack  *webrtc.TrackLocalStaticRTP
	room       *lksdk.Room
	localTrack *lkmedia.PCMLocalTrack
	encoder    *opus.Encoder
	decoder    *opus.Decoder

	mu            sync.Mutex
	agentFrames   map[string][]int16
	announcePCM   []int16
	announceIndex int
	closed        bool
}

type sessionStore struct {
	mu       sync.Mutex
	byID     map[string]*callSession
	byCallID map[string]*callSession
}

func newSessionStore() *sessionStore {
	return &sessionStore{
		byID:     map[string]*callSession{},
		byCallID: map[string]*callSession{},
	}
}

func (s *sessionStore) put(session *callSession) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.byID[session.id] = session
	if session.callID != "" {
		s.byCallID[session.callID] = session
	}
}

func (s *sessionStore) get(id string) *callSession {
	s.mu.Lock()
	defer s.mu.Unlock()
	if session := s.byID[id]; session != nil {
		return session
	}
	return s.byCallID[id]
}

func (s *sessionStore) bind(sessionID, callID string) *callSession {
	s.mu.Lock()
	defer s.mu.Unlock()
	session := s.byID[sessionID]
	if session == nil {
		return nil
	}
	session.callID = callID
	s.byCallID[callID] = session
	return session
}

func (s *sessionStore) remove(id string) *callSession {
	s.mu.Lock()
	defer s.mu.Unlock()
	session := s.byID[id]
	if session == nil {
		session = s.byCallID[id]
	}
	if session == nil {
		return nil
	}
	delete(s.byID, session.id)
	if session.callID != "" {
		delete(s.byCallID, session.callID)
	}
	return session
}

func newPeerConnection(cfg config) (*webrtc.PeerConnection, *webrtc.TrackLocalStaticRTP, error) {
	mediaEngine := &webrtc.MediaEngine{}
	if err := mediaEngine.RegisterCodec(webrtc.RTPCodecParameters{
		RTPCodecCapability: webrtc.RTPCodecCapability{
			MimeType:  webrtc.MimeTypeOpus,
			ClockRate: 48000,
			Channels:  2,
		},
		PayloadType: 111,
	}, webrtc.RTPCodecTypeAudio); err != nil {
		return nil, nil, err
	}

	settingEngine := webrtc.SettingEngine{}
	// Meta offers ICE-lite. Pion would otherwise answer setup:passive and wait
	// as DTLS server, and WhatsApp never finishes that handshake.
	if err := settingEngine.SetAnsweringDTLSRole(webrtc.DTLSRoleClient); err != nil {
		return nil, nil, err
	}
	if cfg.publicIP != "" {
		settingEngine.SetNAT1To1IPs([]string{cfg.publicIP}, webrtc.ICECandidateTypeHost)
	}
	if err := settingEngine.SetEphemeralUDPPortRange(cfg.udpPortStart, cfg.udpPortEnd); err != nil {
		return nil, nil, err
	}

	interceptors := &interceptor.Registry{}
	if err := webrtc.RegisterDefaultInterceptors(mediaEngine, interceptors); err != nil {
		return nil, nil, err
	}

	api := webrtc.NewAPI(
		webrtc.WithMediaEngine(mediaEngine),
		webrtc.WithSettingEngine(settingEngine),
		webrtc.WithInterceptorRegistry(interceptors),
	)
	pc, err := api.NewPeerConnection(webrtc.Configuration{})
	if err != nil {
		return nil, nil, err
	}

	track, err := webrtc.NewTrackLocalStaticRTP(
		webrtc.RTPCodecCapability{MimeType: webrtc.MimeTypeOpus, ClockRate: 48000, Channels: 2},
		"audio",
		"leaf-whatsapp",
	)
	if err != nil {
		_ = pc.Close()
		return nil, nil, err
	}
	if _, err = pc.AddTrack(track); err != nil {
		_ = pc.Close()
		return nil, nil, err
	}
	return pc, track, nil
}

func waitGathering(pc *webrtc.PeerConnection) {
	gatherComplete := webrtc.GatheringCompletePromise(pc)
	<-gatherComplete
}

func (session *callSession) prepareDecoder() error {
	if session.decoder != nil {
		return nil
	}
	decoder, err := opus.NewDecoder(sampleRate, opusChannels)
	if err != nil {
		return err
	}
	session.decoder = decoder
	return nil
}

func (session *callSession) connectMedia(cfg config) error {
	session.mu.Lock()
	started := session.room != nil
	closed := session.closed
	session.mu.Unlock()
	if closed {
		return fmt.Errorf("session closed")
	}
	if started {
		return nil
	}
	return session.startRoom(cfg)
}

func (session *callSession) startRoom(cfg config) error {
	encoder, err := opus.NewEncoder(sampleRate, 1, opus.AppVoIP)
	if err != nil {
		return err
	}
	if err := session.prepareDecoder(); err != nil {
		return err
	}
	session.encoder = encoder
	session.agentFrames = map[string][]int16{}

	localTrack, err := lkmedia.NewPCMLocalTrack(sampleRate, 1, nil)
	if err != nil {
		return err
	}
	session.localTrack = localTrack

	room, err := lksdk.ConnectToRoom(cfg.livekitURL, lksdk.ConnectInfo{
		APIKey:              cfg.livekitKey,
		APISecret:           cfg.livekitSecret,
		RoomName:            session.roomName,
		ParticipantIdentity: "whatsapp-" + session.id,
		ParticipantName:     "WhatsApp",
	}, &lksdk.RoomCallback{
		ParticipantCallback: lksdk.ParticipantCallback{
			OnTrackSubscribed: session.onTrackSubscribed,
		},
	})
	if err != nil {
		return err
	}
	session.room = room

	if _, err = room.LocalParticipant.PublishTrack(localTrack, &lksdk.TrackPublicationOptions{
		Name: "whatsapp",
	}); err != nil {
		room.Disconnect()
		return err
	}

	go session.mixLoop()
	return nil
}

func (session *callSession) onTrackSubscribed(track *webrtc.TrackRemote, _ *lksdk.RemoteTrackPublication, rp *lksdk.RemoteParticipant) {
	if track.Kind() != webrtc.RTPCodecTypeAudio {
		return
	}
	if rp.Identity() == "whatsapp-"+session.id {
		return
	}

	decoder, err := opus.NewDecoder(sampleRate, opusChannels)
	if err != nil {
		log.Printf("decoder: %v", err)
		return
	}

	go func() {
		pcm := make([]int16, frameSamples*opusChannels)
		for {
			packet, _, err := track.ReadRTP()
			if err != nil {
				return
			}
			frame := decodeMono(decoder, packet.Payload, pcm)
			if len(frame) == 0 {
				continue
			}
			session.mu.Lock()
			session.agentFrames[rp.Identity()] = frame
			session.mu.Unlock()
		}
	}()
}

func (session *callSession) onMetaTrack(track *webrtc.TrackRemote) {
	go func() {
		pcm := make([]int16, frameSamples*opusChannels)
		for {
			packet, _, err := track.ReadRTP()
			if err != nil {
				return
			}
			session.mu.Lock()
			decoder := session.decoder
			localTrack := session.localTrack
			session.mu.Unlock()
			if decoder == nil || localTrack == nil {
				continue
			}
			frame := decodeMono(decoder, packet.Payload, pcm)
			if len(frame) == 0 {
				continue
			}
			_ = localTrack.WriteSample(frame)
		}
	}()
}

func decodeMono(decoder *opus.Decoder, payload []byte, pcm []int16) []int16 {
	n, err := decoder.Decode(payload, pcm)
	if err != nil || n == 0 {
		return nil
	}
	frame := make([]int16, n)
	for i := 0; i < n; i++ {
		left := int32(pcm[i*opusChannels])
		right := int32(pcm[i*opusChannels+1])
		frame[i] = int16((left + right) / 2)
	}
	return frame
}

func (session *callSession) mixLoop() {
	ticker := time.NewTicker(20 * time.Millisecond)
	defer ticker.Stop()
	payload := make([]byte, opusPayloadMax)
	mixed := make([]int16, frameSamples)
	var seq uint16
	var timestamp uint32

	for range ticker.C {
		session.mu.Lock()
		if session.closed {
			session.mu.Unlock()
			return
		}
		for i := range mixed {
			mixed[i] = 0
		}
		for _, frame := range session.agentFrames {
			limit := len(frame)
			if limit > frameSamples {
				limit = frameSamples
			}
			for i := 0; i < limit; i++ {
				sum := int32(mixed[i]) + int32(frame[i])
				if sum > 32767 {
					sum = 32767
				}
				if sum < -32768 {
					sum = -32768
				}
				mixed[i] = int16(sum)
			}
		}
		if session.announceIndex < len(session.announcePCM) {
			for i := 0; i < frameSamples && session.announceIndex < len(session.announcePCM); i++ {
				sum := int32(mixed[i]) + int32(session.announcePCM[session.announceIndex])
				if sum > 32767 {
					sum = 32767
				}
				if sum < -32768 {
					sum = -32768
				}
				mixed[i] = int16(sum)
				session.announceIndex++
			}
		}
		session.mu.Unlock()

		n, err := session.encoder.Encode(mixed, payload)
		if err != nil || n == 0 || session.metaTrack == nil {
			continue
		}
		seq++
		timestamp += frameSamples
		if err := session.writeOpus(payload[:n], seq, timestamp); err != nil {
			log.Printf("write opus: %v", err)
		}
	}
}

func (session *callSession) writeOpus(payload []byte, seq uint16, timestamp uint32) error {
	return session.metaTrack.WriteRTP(buildRTP(payload, seq, timestamp))
}

func (session *callSession) playAnnouncement(path string) {
	samples, rate, err := readWAVMono(path)
	if err != nil {
		log.Printf("announce file: %v", err)
		return
	}
	session.mu.Lock()
	session.announcePCM = resampleTo48k(samples, rate)
	session.announceIndex = 0
	session.mu.Unlock()
}

func (session *callSession) close() {
	session.mu.Lock()
	session.closed = true
	session.mu.Unlock()
	if session.room != nil {
		session.room.Disconnect()
	}
	if session.localTrack != nil {
		session.localTrack.Close()
	}
	if session.pc != nil {
		_ = session.pc.Close()
	}
}

func newSessionID() string {
	return fmt.Sprintf("sess-%d", time.Now().UnixNano())
}
