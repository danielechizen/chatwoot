FROM golang:1.26-bookworm AS build
WORKDIR /src
RUN apt-get update && apt-get install -y --no-install-recommends libopus-dev libopusfile-dev libsoxr-dev pkg-config && rm -rf /var/lib/apt/lists/*
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=1 go build -o /leaf-whatsapp-connector .

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends libopus0 libopusfile0 libsoxr0 espeak-ng ffmpeg && rm -rf /var/lib/apt/lists/*
RUN espeak-ng -v pt-br "Esta ligação será gravada." --stdout | ffmpeg -i pipe:0 -ac 1 -ar 48000 /announce.wav
COPY --from=build /leaf-whatsapp-connector /usr/local/bin/leaf-whatsapp-connector
EXPOSE 8090
ENTRYPOINT ["/usr/local/bin/leaf-whatsapp-connector"]
