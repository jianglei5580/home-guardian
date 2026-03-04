/// Home Guardian App 配置
class AppConfig {
  // 服务器地址（改成你的后端IP）
  static const String serverHost = '192.168.1.100';
  static const int serverPort = 8000;
  
  static String get baseUrl => 'http://$serverHost:$serverPort';
  static String get wsUrl => 'ws://$serverHost:$serverPort/ws';
  static String get apiUrl => '$baseUrl/api/v1';
}
