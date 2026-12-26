package main

import (
	"encoding/binary"
	"os"
)

func readWAVMono(path string) ([]int16, int, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, 0, err
	}
	if len(data) < 44 {
		return nil, 0, os.ErrInvalid
	}

	channels := int(binary.LittleEndian.Uint16(data[22:24]))
	sampleRate := int(binary.LittleEndian.Uint32(data[24:28]))
	bits := int(binary.LittleEndian.Uint16(data[34:36]))
	if bits != 16 || channels < 1 {
		return nil, 0, os.ErrInvalid
	}

	pcmBytes := data[44:]
	sampleCount := len(pcmBytes) / 2 / channels
	samples := make([]int16, sampleCount)
	for i := 0; i < sampleCount; i++ {
		offset := i * channels * 2
		samples[i] = int16(binary.LittleEndian.Uint16(pcmBytes[offset : offset+2]))
	}
	return samples, sampleRate, nil
}

func resampleTo48k(samples []int16, sampleRate int) []int16 {
	if sampleRate == 48000 || sampleRate == 0 {
		return samples
	}
	ratio := float64(sampleRate) / 48000.0
	outLen := int(float64(len(samples)) / ratio)
	out := make([]int16, outLen)
	for i := 0; i < outLen; i++ {
		src := int(float64(i) * ratio)
		if src >= len(samples) {
			src = len(samples) - 1
		}
		out[i] = samples[src]
	}
	return out
}
