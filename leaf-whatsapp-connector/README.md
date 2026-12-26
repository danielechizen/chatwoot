# Leaf WhatsApp connector

This process stays outside the Chatwoot image. It terminates the WhatsApp Cloud WebRTC leg and publishes that audio into a LiveKit room. LiveKit remains the media server.

Build and run it with `deploy/whatsapp-calling/docker-compose.yml`. The Chatwoot image build does not compile this binary.
