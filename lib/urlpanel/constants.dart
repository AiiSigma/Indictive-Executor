const String kServerBaseUrl = 'http://console.miuntech.my.id:5026';
const String kChatWsUrl     = 'ws://console.miuntech.my.id:5026';

const Map<String, dynamic> kIceServers = {
  'iceServers': [
    {'urls': 'stun:stun.l.google.com:19302'},
    {'urls': 'stun:stun1.l.google.com:19302'},
    {
      'urls': 'turn:global.relay.metered.ca:80',
      'username': '76a657e5b7f5ca9898f13317',
      'credential': '7VxILMu0HBhQHWDI',
    },
    {
      'urls': 'turn:global.relay.metered.ca:443',
      'username': '76a657e5b7f5ca9898f13317',
      'credential': '7VxILMu0HBhQHWDI',
    },
    {
      'urls': 'turn:global.relay.metered.ca:443?transport=tcp',
      'username': '76a657e5b7f5ca9898f13317',
      'credential': '7VxILMu0HBhQHWDI',
    },
  ],
  'sdpSemantics': 'unified-plan',
  'iceCandidatePoolSize': 10,
};