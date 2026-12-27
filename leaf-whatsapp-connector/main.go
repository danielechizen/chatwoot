package main

import (
	"encoding/json"
	"log"
	"net/http"
	"strings"

	"github.com/pion/webrtc/v4"
)

type inboundRequest struct {
	CallID   string `json:"call_id"`
	RoomName string `json:"room_name"`
	SDPOffer string `json:"sdp_offer"`
}

type outboundRequest struct {
	RoomName string `json:"room_name"`
}

type bindRequest struct {
	CallID string `json:"call_id"`
}

type answerRequest struct {
	SDPAnswer string `json:"sdp_answer"`
}

func main() {
	cfg := loadConfig()
	if cfg.token == "" || cfg.livekitURL == "" || cfg.livekitKey == "" || cfg.livekitSecret == "" {
		log.Fatal("CONNECTOR_TOKEN, LIVEKIT_URL, LIVEKIT_API_KEY and LIVEKIT_API_SECRET are required")
	}

	store := newSessionStore()
	mux := http.NewServeMux()
	mux.HandleFunc("/health", func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("ok"))
	})
	mux.HandleFunc("/v1/calls/inbound", authorized(cfg, func(w http.ResponseWriter, r *http.Request) {
		handleInbound(cfg, store, w, r)
	}))
	mux.HandleFunc("/v1/calls/outbound", authorized(cfg, func(w http.ResponseWriter, r *http.Request) {
		handleOutbound(cfg, store, w, r)
	}))
	mux.HandleFunc("/v1/calls/", authorized(cfg, func(w http.ResponseWriter, r *http.Request) {
		handleCallAction(cfg, store, w, r)
	}))

	log.Printf("leaf whatsapp connector listening on %s", cfg.listenAddr)
	log.Fatal(http.ListenAndServe(cfg.listenAddr, mux))
}

func authorized(cfg config, next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		header := r.Header.Get("Authorization")
		if header != "Bearer "+cfg.token {
			http.Error(w, "unauthorized", http.StatusUnauthorized)
			return
		}
		next(w, r)
	}
}

func handleInbound(cfg config, store *sessionStore, w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, "method", http.StatusMethodNotAllowed)
		return
	}
	var req inboundRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
		http.Error(w, "invalid json", http.StatusBadRequest)
		return
	}
	if existing := store.get(req.CallID); existing != nil && existing.sdpAnswer != "" {
		writeJSON(w, map[string]string{"sdp_answer": existing.sdpAnswer})
		return
	}
	if req.CallID == "" || req.RoomName == "" || req.SDPOffer == "" {
		http.Error(w, "missing fields", http.StatusBadRequest)
		return
	}

	session, err := startInbound(cfg, req)
	if err != nil {
		log.Printf("inbound: %v", err)
		http.Error(w, "inbound failed", http.StatusBadGateway)
		return
	}
	store.put(session)
	writeJSON(w, map[string]string{"sdp_answer": session.sdpAnswer})
}

func handleOutbound(cfg config, store *sessionStore, w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, "method", http.StatusMethodNotAllowed)
		return
	}
	var req outboundRequest
	if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.RoomName == "" {
		http.Error(w, "invalid json", http.StatusBadRequest)
		return
	}
	session, offer, err := startOutbound(cfg, req.RoomName)
	if err != nil {
		log.Printf("outbound: %v", err)
		http.Error(w, "outbound failed", http.StatusBadGateway)
		return
	}
	store.put(session)
	writeJSON(w, map[string]string{"session_id": session.id, "sdp_offer": offer})
}

func handleCallAction(cfg config, store *sessionStore, w http.ResponseWriter, r *http.Request) {
	path := strings.TrimPrefix(r.URL.Path, "/v1/calls/")
	parts := strings.Split(path, "/")
	if len(parts) == 0 || parts[0] == "" {
		http.NotFound(w, r)
		return
	}
	id := parts[0]
	action := ""
	if len(parts) > 1 {
		action = parts[1]
	}

	if r.Method == http.MethodDelete && action == "" {
		if session := store.remove(id); session != nil {
			session.close()
		}
		w.WriteHeader(http.StatusNoContent)
		return
	}

	session := store.get(id)
	if session == nil {
		http.NotFound(w, r)
		return
	}

	switch {
	case r.Method == http.MethodPost && action == "bind":
		var req bindRequest
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.CallID == "" {
			http.Error(w, "invalid json", http.StatusBadRequest)
			return
		}
		store.bind(session.id, req.CallID)
		writeJSON(w, map[string]string{"ok": "true"})
	case r.Method == http.MethodPost && action == "answer":
		var req answerRequest
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil || req.SDPAnswer == "" {
			http.Error(w, "invalid json", http.StatusBadRequest)
			return
		}
		if err := session.pc.SetRemoteDescription(webrtc.SessionDescription{
			Type: webrtc.SDPTypeAnswer,
			SDP:  req.SDPAnswer,
		}); err != nil {
			http.Error(w, "answer failed", http.StatusBadGateway)
			return
		}
		writeJSON(w, map[string]string{"ok": "true"})
	case r.Method == http.MethodPost && action == "media":
		if err := session.connectMedia(cfg); err != nil {
			log.Printf("media: %v", err)
			http.Error(w, "media failed", http.StatusBadGateway)
			return
		}
		writeJSON(w, map[string]string{"ok": "true"})
	case r.Method == http.MethodPost && action == "announce":
		session.playAnnouncement(cfg.announceFile)
		writeJSON(w, map[string]string{"ok": "true"})
	default:
		http.NotFound(w, r)
	}
}

func startInbound(cfg config, req inboundRequest) (*callSession, error) {
	pc, track, err := newPeerConnection(cfg)
	if err != nil {
		return nil, err
	}
	session := &callSession{
		id:        req.CallID,
		callID:    req.CallID,
		roomName:  req.RoomName,
		pc:        pc,
		metaTrack: track,
	}
	pc.OnTrack(func(remote *webrtc.TrackRemote, _ *webrtc.RTPReceiver) {
		session.onMetaTrack(remote)
	})
	if err := pc.SetRemoteDescription(webrtc.SessionDescription{Type: webrtc.SDPTypeOffer, SDP: req.SDPOffer}); err != nil {
		session.close()
		return nil, err
	}
	answer, err := pc.CreateAnswer(nil)
	if err != nil {
		session.close()
		return nil, err
	}
	if err := pc.SetLocalDescription(answer); err != nil {
		session.close()
		return nil, err
	}
	waitGathering(pc)
	session.sdpAnswer = pc.LocalDescription().SDP
	if err := session.prepareDecoder(); err != nil {
		session.close()
		return nil, err
	}
	return session, nil
}

func startOutbound(cfg config, roomName string) (*callSession, string, error) {
	pc, track, err := newPeerConnection(cfg)
	if err != nil {
		return nil, "", err
	}
	session := &callSession{
		id:        newSessionID(),
		roomName:  roomName,
		pc:        pc,
		metaTrack: track,
	}
	pc.OnTrack(func(remote *webrtc.TrackRemote, _ *webrtc.RTPReceiver) {
		session.onMetaTrack(remote)
	})
	offer, err := pc.CreateOffer(nil)
	if err != nil {
		session.close()
		return nil, "", err
	}
	if err := pc.SetLocalDescription(offer); err != nil {
		session.close()
		return nil, "", err
	}
	waitGathering(pc)
	if err := session.startRoom(cfg); err != nil {
		session.close()
		return nil, "", err
	}
	return session, pc.LocalDescription().SDP, nil
}

func writeJSON(w http.ResponseWriter, payload map[string]string) {
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(payload)
}
