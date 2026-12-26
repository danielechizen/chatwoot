import { Room, RoomEvent, Track } from 'livekit-client';

let room = null;
let audioElements = [];

const clearAudio = () => {
  audioElements.forEach(element => {
    element.remove();
  });
  audioElements = [];
};

export const disconnectLivekitRoom = async () => {
  if (room) {
    await room.disconnect();
    room = null;
  }
  clearAudio();
};

export const connectLivekitRoom = async ({ url, token, publish }) => {
  await disconnectLivekitRoom();
  room = new Room();
  room.on(RoomEvent.TrackSubscribed, track => {
    if (track.kind !== Track.Kind.Audio) return;
    const element = track.attach();
    element.autoplay = true;
    document.body.appendChild(element);
    audioElements.push(element);
  });
  await room.connect(url, token);
  if (publish) {
    await room.localParticipant.setMicrophoneEnabled(true);
  }
  return room;
};

export const setMicrophoneMuted = async muted => {
  if (!room) return;
  await room.localParticipant.setMicrophoneEnabled(!muted);
};
