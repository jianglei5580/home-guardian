import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../api_service.dart';
import '../config.dart';
import '../models.dart';

class AppState extends ChangeNotifier {
  final ApiService _api = ApiService();
  
  List<CameraInfo> cameras = [];
  List<EventInfo> events = [];
  List<AnalysisResult> analyses = [];
  Map<String, dynamic> stats = {};
  bool loading = false;
  String? error;
  
  WebSocketChannel? _wsChannel;
  Timer? _refreshTimer;

  AppState() {
    _init();
  }

  Future<void> _init() async {
    await refresh();
    _connectWebSocket();
    // 每30秒刷新一次
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => refresh(),
    );
  }

  Future<void> refresh() async {
    loading = true;
    notifyListeners();
    
    try {
      final results = await Future.wait([
        _api.getCameras(),
        _api.getEvents(limit: 20),
        _api.getAnalyses(limit: 10),
        _api.getStats(),
      ]);
      
      cameras = results[0] as List<CameraInfo>;
      events = results[1] as List<EventInfo>;
      analyses = results[2] as List<AnalysisResult>;
      stats = results[3] as Map<String, dynamic>;
      error = null;
    } catch (e) {
      error = e.toString();
    }
    
    loading = false;
    notifyListeners();
  }

  void _connectWebSocket() {
    try {
      _wsChannel = WebSocketChannel.connect(Uri.parse(AppConfig.wsUrl));
      _wsChannel!.stream.listen(
        (message) {
          final data = json.decode(message);
          if (data['type'] == 'new_frame') {
            // 有新帧，刷新数据
            refresh();
          }
        },
        onDone: () {
          // 断线重连
          Future.delayed(const Duration(seconds: 5), _connectWebSocket);
        },
        onError: (_) {
          Future.delayed(const Duration(seconds: 5), _connectWebSocket);
        },
      );
    } catch (_) {
      Future.delayed(const Duration(seconds: 5), _connectWebSocket);
    }
  }

  Future<String> askQuestion(String cameraId, String question) async {
    try {
      final result = await _api.askQuestion(cameraId, question);
      return result['result'] ?? '无法获取回答';
    } catch (e) {
      return '提问失败: $e';
    }
  }

  Future<String> triggerAnalysis(String cameraId) async {
    try {
      final result = await _api.triggerAnalysis(cameraId);
      await refresh();
      return result['result'] ?? '分析完成';
    } catch (e) {
      return '分析失败: $e';
    }
  }

  @override
  void dispose() {
    _wsChannel?.sink.close();
    _refreshTimer?.cancel();
    super.dispose();
  }
}
