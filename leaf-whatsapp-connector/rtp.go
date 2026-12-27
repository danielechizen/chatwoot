package main

import "github.com/pion/rtp"

func buildRTP(payload []byte, seq uint16, timestamp uint32) *rtp.Packet {
	return &rtp.Packet{
		Header: rtp.Header{
			Version:        2,
			PayloadType:    111,
			SequenceNumber: seq,
			Timestamp:      timestamp,
			SSRC:           0x4c454146,
		},
		Payload: payload,
	}
}
