package main

import "testing"

func TestReadWAVMonoReadsBundledAnnouncement(t *testing.T) {
	samples, rate, err := readWAVMono("announce.wav")
	if err != nil {
		t.Fatal(err)
	}
	if rate != 48000 {
		t.Fatalf("sample rate = %d, want 48000", rate)
	}
	if len(samples) < 48000 {
		t.Fatalf("announcement is too short: %d samples", len(samples))
	}

	peak := 0
	for _, sample := range samples {
		value := int(sample)
		if value < 0 {
			value = -value
		}
		if value > peak {
			peak = value
		}
	}
	if peak < 1000 {
		t.Fatalf("announcement peak = %d, want audible PCM", peak)
	}
}
