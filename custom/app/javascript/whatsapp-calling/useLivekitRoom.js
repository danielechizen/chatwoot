import {
  ConnectionState,
  LogLevel,
  Room,
  RoomEvent,
  Track,
  setLogLevel,
} from 'livekit-client';

setLogLevel(LogLevel.silent);

let room = null;
let audioElements = [];
let connectGeneration = 0;
let connectChain = Promise.resolve();

const clearAudio = () => {
  audioElements.forEach(element => {
    element.remove();
  });
  audioElements = [];
};

const runExclusive = task => {
  const next = connectChain.then(task, task);
  connectChain = next.catch(() => {});
  return next;
};

const attachRemoteAudio = track => {
  if (track.kind !== Track.Kind.Audio) return;
  const element = track.attach();
  element.autoplay = true;
  document.body.appendChild(element);
  audioElements.push(element);
};

const publishMicrophone = async nextRoom => {
  try {
    await nextRoom.localParticipant.setMicrophoneEnabled(true);
  } catch (error) {
    if (nextRoom.state !== ConnectionState.Connected) throw error;
    try {
      await nextRoom.localParticipant.setMicrophoneEnabled(true);
    } catch (retryError) {
      if (nextRoom.state !== ConnectionState.Connected) throw retryError;
      return false;
    }
  }

  return nextRoom.localParticipant.isMicrophoneEnabled;
};

export const disconnectLivekitRoom = async () => {
  connectGeneration += 1;
  const current = room;
  room = null;
  if (current) {
    await current.disconnect();
  }
  clearAudio();
};

export const connectLivekitRoom = ({ url, token, publish }) =>
  runExclusive(async () => {
    const generation = connectGeneration + 1;
    connectGeneration = generation;

    if (room) {
      const previous = room;
      room = null;
      await previous.disconnect();
      clearAudio();
    }

    if (generation !== connectGeneration) return null;

    const nextRoom = new Room({
      disconnectOnPageLeave: false,
      adaptiveStream: false,
      dynacast: false,
    });
    room = nextRoom;
    nextRoom.on(RoomEvent.TrackSubscribed, attachRemoteAudio);
    nextRoom.on(RoomEvent.Disconnected, () => {
      if (room === nextRoom) {
        room = null;
        clearAudio();
      }
    });

    await nextRoom.connect(url, token);
    if (generation !== connectGeneration || room !== nextRoom) {
      await nextRoom.disconnect();
      return null;
    }

    let microphonePublished = true;
    if (publish) {
      microphonePublished = await publishMicrophone(nextRoom);
    }

    if (generation !== connectGeneration || room !== nextRoom) {
      return null;
    }

    if (nextRoom.state !== ConnectionState.Connected) {
      throw new Error('livekit room disconnected before audio was ready');
    }

    return { room: nextRoom, microphonePublished };
  });

export const setMicrophoneMuted = async muted => {
  if (!room) return;
  await room.localParticipant.setMicrophoneEnabled(!muted);
};
