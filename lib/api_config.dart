class ApiConfig {
  static const String baseUrl = 'http://hoxtenhafz.jscloud.my.id:2004';
  static const String wsUrl = 'ws://hoxtenhafz.jscloud.my.id:2004';

  /// Helper untuk membuat URL API lengkap
  /// Contoh: ApiConfig.get('/listUsers?key=abc')
  /// Hasil: 'http://hoxtenhafz.jscloud.my.id:2004/listUsers?key=abc'
  static String get(String path) => '$baseUrl$path';

  /// Helper untuk membuat WebSocket URL
  /// Contoh: ApiConfig.getWs('/')
  /// Hasil: 'ws://hoxtenhafz.jscloud.my.id:2004/'
  static String getWs(String path) => '$wsUrl$path';
}
