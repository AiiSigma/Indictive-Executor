const String kServerBaseUrl = 'http://127.0.0.1:3000';
const String kChatWsUrl     = 'ws://127.0.0.1:3000';

const Map<String, dynamic> kIceServers = {
  'iceServers': [
    {
      'urls': 'stun:stun.relay.metered.ca:80',
    },
    {
      'urls': 'turn:global.relay.metered.ca:80',
      'username': 'bea92f740137712a13587732',
      'credential': '90ejs71Uo/TjB9f1',
    },
    {
      'urls': 'turn:global.relay.metered.ca:80?transport=tcp',
      'username': 'bea92f740137712a13587732',
      'credential': '90ejs71Uo/TjB9f1',
    },
    {
      'urls': 'turn:global.relay.metered.ca:443',
      'username': 'bea92f740137712a13587732',
      'credential': '90ejs71Uo/TjB9f1',
    },
    {
      'urls': 'turns:global.relay.metered.ca:443?transport=tcp',
      'username': 'bea92f740137712a13587732',
      'credential': '90ejs71Uo/TjB9f1',
    },
  ],
  'sdpSemantics': 'unified-plan',
  'iceCandidatePoolSize': 10,
};