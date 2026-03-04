/// Home Guardian API 服务
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';
import 'models.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // ===== 摄像头 =====
  
  Future<List<CameraInfo>> getCameras() async {
    final resp = await http.get(Uri.parse('${AppConfig.apiUrl}/cameras'));
    if (resp.statusCode == 200) {
      final List list = json.decode(resp.body);
      return list.map((j) => CameraInfo.fromJson(j)).toList();
    }
    throw Exception('Failed to load cameras');
  }

  String getLatestFrameUrl(String cameraId) {
    return '${AppConfig.apiUrl}/cameras/$cameraId/latest';
  }

  String getFrameImageUrl(int frameId) {
    return '${AppConfig.apiUrl}/frames/$frameId/image';
  }

  String getStreamUrl(String cameraId) {
    // ESP32-CAM 本地流地址（需要在同一网络）
    return 'http://${AppConfig.serverHost}:${AppConfig.serverPort}/api/v1/cameras/$cameraId/stream';
  }

  Future<List<FrameInfo>> getFrames(String cameraId, {int limit = 20}) async {
    final resp = await http.get(
      Uri.parse('${AppConfig.apiUrl}/cameras/$cameraId/frames?limit=$limit'),
    );
    if (resp.statusCode == 200) {
      final List list = json.decode(resp.body);
      return list.map((j) => FrameInfo.fromJson(j)).toList();
    }
    throw Exception('Failed to load frames');
  }

  // ===== AI 分析 =====
  
  Future<Map<String, dynamic>> triggerAnalysis(String cameraId) async {
    final resp = await http.post(
      Uri.parse('${AppConfig.apiUrl}/cameras/$cameraId/analyze'),
    );
    if (resp.statusCode == 200) {
      return json.decode(resp.body);
    }
    throw Exception('Analysis failed');
  }

  Future<Map<String, dynamic>> askQuestion(String cameraId, String question) async {
    final resp = await http.post(
      Uri.parse('${AppConfig.apiUrl}/cameras/$cameraId/ask'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'question': question}),
    );
    if (resp.statusCode == 200) {
      return json.decode(resp.body);
    }
    throw Exception('Ask failed');
  }

  Future<List<AnalysisResult>> getAnalyses({String? cameraId, int limit = 20}) async {
    String url = '${AppConfig.apiUrl}/analyses?limit=$limit';
    if (cameraId != null) url += '&camera_id=$cameraId';
    
    final resp = await http.get(Uri.parse(url));
    if (resp.statusCode == 200) {
      final List list = json.decode(resp.body);
      return list.map((j) => AnalysisResult.fromJson(j)).toList();
    }
    throw Exception('Failed to load analyses');
  }

  // ===== 事件 =====
  
  Future<List<EventInfo>> getEvents({String? cameraId, int limit = 50}) async {
    String url = '${AppConfig.apiUrl}/events?limit=$limit';
    if (cameraId != null) url += '&camera_id=$cameraId';
    
    final resp = await http.get(Uri.parse(url));
    if (resp.statusCode == 200) {
      final List list = json.decode(resp.body);
      return list.map((j) => EventInfo.fromJson(j)).toList();
    }
    throw Exception('Failed to load events');
  }

  // ===== 统计 =====
  
  Future<Map<String, dynamic>> getStats() async {
    final resp = await http.get(Uri.parse('${AppConfig.apiUrl}/stats'));
    if (resp.statusCode == 200) {
      return json.decode(resp.body);
    }
    throw Exception('Failed to load stats');
  }
}
