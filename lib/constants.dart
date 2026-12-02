// urlpanel/constants.dart
// ═══════════════════════════════════════════════════════════════════════════
// GLOBAL CONFIG — semua endpoint & konstanta terpusat di sini
// ═══════════════════════════════════════════════════════════════════════════

// ─── HTTP API Base URL ─────────────────────────────────────────────────────
const String kServerBaseUrl =
    'http://rescode.r-cloud.my.id:25565';

// ─── WebSocket URL (chat & WebRTC call) ────────────────────────────────────
// Sesuaikan path sesuai endpoint WS server lu:
//   - kalau di root:    ws://host:port
//   - kalau di /ws:     ws://host:port/ws
//   - kalau di /socket: ws://host:port/socket
const String kChatWsUrl =
    'ws://rescode.r-cloud.my.id:25565';