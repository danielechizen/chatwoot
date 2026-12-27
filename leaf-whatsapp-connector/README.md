# Leaf WhatsApp connector

This process stays outside the Chatwoot image. It terminates the WhatsApp Cloud WebRTC leg and publishes that audio into a LiveKit room. LiveKit remains the media server.

An inbound call only prepares the SDP answer. The answer uses `setup:active` so the connector starts DTLS as the client against Meta's ICE-lite offer. The connector joins the LiveKit room and sends RTP to Meta after Chatwoot calls `POST /v1/calls/:id/media`, which happens when the agent accepts.

Build and run it with `deploy/whatsapp-calling/docker-compose.yml`. The Chatwoot image build does not compile this binary.
