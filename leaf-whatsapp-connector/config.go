package main

import (
	"os"
	"strconv"
)

type config struct {
	listenAddr    string
	token         string
	livekitURL    string
	livekitKey    string
	livekitSecret string
	publicIP      string
	udpPortStart  uint16
	udpPortEnd    uint16
	announceFile  string
}

func loadConfig() config {
	return config{
		listenAddr:    envOr("CONNECTOR_LISTEN", ":8090"),
		token:         os.Getenv("CONNECTOR_TOKEN"),
		livekitURL:    os.Getenv("LIVEKIT_URL"),
		livekitKey:    os.Getenv("LIVEKIT_API_KEY"),
		livekitSecret: os.Getenv("LIVEKIT_API_SECRET"),
		publicIP:      os.Getenv("CONNECTOR_PUBLIC_IP"),
		udpPortStart:  uint16(envInt("CONNECTOR_UDP_PORT_START", 40000)),
		udpPortEnd:    uint16(envInt("CONNECTOR_UDP_PORT_END", 40100)),
		announceFile:  envOr("CONNECTOR_ANNOUNCE_FILE", "/announce.wav"),
	}
}

func envOr(key, fallback string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return fallback
}

func envInt(key string, fallback int) int {
	value := os.Getenv(key)
	if value == "" {
		return fallback
	}
	parsed, err := strconv.Atoi(value)
	if err != nil {
		return fallback
	}
	return parsed
}
