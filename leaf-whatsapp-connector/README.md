# Leaf WhatsApp connector

This process stays outside the Chatwoot image. It terminates the WhatsApp Cloud WebRTC leg and publishes that audio into a LiveKit room. LiveKit remains the media server.

An inbound call only prepares the SDP answer. The answer uses `setup:active` so the connector starts DTLS as the client against Meta's ICE-lite offer. The connector joins the LiveKit room and sends RTP to Meta after Chatwoot calls `POST /v1/calls/:id/media`, which happens when the agent accepts.

After accept, Chatwoot calls `POST /v1/calls/:id/announce`. The connector mixes `/announce.wav` into the audio sent to Meta. That file is PCM 16-bit mono at 48 kHz, with a standard 44-byte WAV header. To use another recording, mount a compatible WAV into the container and set `CONNECTOR_ANNOUNCE_FILE` to that path. Recreate the connector after changing the file or the variable. The Chatwoot image does not need a rebuild for an announcement-only change.

Build and run it with `deploy/whatsapp-calling/docker-compose.yml`. The Chatwoot image build does not compile this binary.
