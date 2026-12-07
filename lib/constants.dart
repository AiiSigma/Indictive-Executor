// urlpanel/constants.dart
// ═══════════════════════════════════════════════════════════════════════════
// GLOBAL CONFIG — semua endpoint & konstanta terpusat di sini
// ═══════════════════════════════════════════════════════════════════════════

// ─── HTTP API Base URL ─────────────────────────────────────────────────────
const String kServerBaseUrl =
    'http://syahidapk1.syahidneww.dpdns.org';

// ─── WebSocket URL (chat & WebRTC call) ────────────────────────────────────
// Sesuaikan path sesuai endpoint WS server lu:
//   - kalau di root:    ws://host:port
//   - kalau di /ws:     ws://host:port/ws
//   - kalau di /socket: ws://host:port/socket
const String kChatWsUrl =
    'ws://syahidapk1.syahidneww.dpdns.org';