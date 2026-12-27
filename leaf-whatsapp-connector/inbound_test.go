package main

import (
	"testing"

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
