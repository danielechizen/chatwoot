package main

import (
	"strings"
	"testing"
	"time"

	"github.com/pion/webrtc/v4"
)

func TestStartInboundDoesNotJoinRoomOrSendMedia(t *testing.T) {
	cfg := config{udpPortStart: 40000, udpPortEnd: 40100}
	offerPC, err := webrtc.NewPeerConnection(webrtc.Configuration{})
	if err != nil {
		t.Fatal(err)
	}
	defer offerPC.Close()

	if _, err = offerPC.AddTransceiverFromKind(webrtc.RTPCodecTypeAudio); err != nil {
		t.Fatal(err)
	}
	offer, err := offerPC.CreateOffer(nil)
	if err != nil {
		t.Fatal(err)
	}
	if err = offerPC.SetLocalDescription(offer); err != nil {
		t.Fatal(err)
	}
	waitGathering(offerPC)

	session, err := startInbound(cfg, inboundRequest{
		CallID:   "wacid.test",
		RoomName: "leaf-call-test",
		SDPOffer: offerPC.LocalDescription().SDP,
	})
	if err != nil {
		t.Fatal(err)
	}
	defer session.close()

	if session.sdpAnswer == "" {
		t.Fatal("expected an SDP answer for pre-accept")
	}
	if session.room != nil {
		t.Fatal("inbound prepare joined the LiveKit room before accept")
	}
	if session.localTrack != nil {
		t.Fatal("inbound prepare published a LiveKit track before accept")
	}
	if session.encoder != nil {
		t.Fatal("inbound prepare started the Meta RTP encoder before accept")
	}
}

func TestStartInboundAnswersMetaOfferAsDTLSClient(t *testing.T) {
	offerPC, offerSDP := iceLiteOffer(t)
	defer offerPC.Close()

	session, err := startInbound(config{udpPortStart: 40000, udpPortEnd: 40100}, inboundRequest{
		CallID:   "wacid.meta",
		RoomName: "leaf-call-meta",
		SDPOffer: offerSDP,
	})
	if err != nil {
		t.Fatal(err)
	}
	defer session.close()

	if !strings.Contains(session.sdpAnswer, "a=setup:active") {
		t.Fatalf("answer to ICE-lite Meta offer must start DTLS as client, got:\n%s", session.sdpAnswer)
	}
	if strings.Contains(session.sdpAnswer, "a=setup:passive") {
		t.Fatalf("answer still has setup:passive:\n%s", session.sdpAnswer)
	}

	received := make(chan struct{}, 1)
	offerPC.OnTrack(func(track *webrtc.TrackRemote, _ *webrtc.RTPReceiver) {
		if _, _, err := track.ReadRTP(); err == nil {
			select {
			case received <- struct{}{}:
			default:
			}
		}
	})
	if err = offerPC.SetRemoteDescription(webrtc.SessionDescription{
		Type: webrtc.SDPTypeAnswer,
		SDP:  session.sdpAnswer,
	}); err != nil {
		t.Fatal(err)
	}

	deadline := time.Now().Add(5 * time.Second)
	for session.pc.ConnectionState() != webrtc.PeerConnectionStateConnected {
		if time.Now().After(deadline) {
			t.Fatalf("DTLS did not connect: ice=%s pc=%s", session.pc.ICEConnectionState(), session.pc.ConnectionState())
		}
		time.Sleep(20 * time.Millisecond)
	}

	writeDeadline := time.Now().Add(2 * time.Second)
	var seq uint16
	var timestamp uint32
	for {
		seq++
		timestamp += 960
		if err = session.metaTrack.WriteRTP(buildRTP([]byte{0xf8, 0xff, 0xfe}, seq, timestamp)); err != nil {
			t.Fatal(err)
		}
		select {
		case <-received:
			return
		default:
		}
		if time.Now().After(writeDeadline) {
			t.Fatal("SRTP came up, but the ICE-lite peer received no RTP")
		}
		time.Sleep(20 * time.Millisecond)
	}
}

func iceLiteOffer(t *testing.T) (*webrtc.PeerConnection, string) {
	t.Helper()

	mediaEngine := &webrtc.MediaEngine{}
	if err := mediaEngine.RegisterCodec(webrtc.RTPCodecParameters{
		RTPCodecCapability: webrtc.RTPCodecCapability{
			MimeType:  webrtc.MimeTypeOpus,
			ClockRate: 48000,
			Channels:  2,
		},
		PayloadType: 111,
	}, webrtc.RTPCodecTypeAudio); err != nil {
		t.Fatal(err)
	}

	settingEngine := webrtc.SettingEngine{}
	settingEngine.SetLite(true)
	api := webrtc.NewAPI(
		webrtc.WithMediaEngine(mediaEngine),
		webrtc.WithSettingEngine(settingEngine),
	)
	pc, err := api.NewPeerConnection(webrtc.Configuration{})
	if err != nil {
		t.Fatal(err)
	}
	if _, err = pc.AddTransceiverFromKind(webrtc.RTPCodecTypeAudio); err != nil {
		_ = pc.Close()
		t.Fatal(err)
	}
	offer, err := pc.CreateOffer(nil)
	if err != nil {
		_ = pc.Close()
		t.Fatal(err)
	}
	if err = pc.SetLocalDescription(offer); err != nil {
		_ = pc.Close()
		t.Fatal(err)
	}
	waitGathering(pc)

	sdp := pc.LocalDescription().SDP
	if !strings.Contains(sdp, "a=ice-lite") {
		_ = pc.Close()
		t.Fatal("expected an ICE-lite offer")
	}
	if !strings.Contains(sdp, "a=setup:actpass") {
		_ = pc.Close()
		t.Fatal("expected setup:actpass in the offer")
	}
	return pc, sdp
}
