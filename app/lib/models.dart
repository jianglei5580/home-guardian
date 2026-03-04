/// Home Guardian 数据模型

class CameraInfo {
  final String cameraId;
  final String name;
  final String location;
  final bool isOnline;
  final String? lastSeen;
  final int wifiRssi;
  final String ipAddress;

  CameraInfo({
    required this.cameraId,
    required this.name,
    this.location = '',
    this.isOnline = false,
    this.lastSeen,
    this.wifiRssi = 0,
    this.ipAddress = '',
  });

  factory CameraInfo.fromJson(Map<String, dynamic> json) {
    return CameraInfo(
      cameraId: json['camera_id'] ?? '',
      name: json['name'] ?? json['camera_id'] ?? '',
      location: json['location'] ?? '',
      isOnline: json['is_online'] ?? false,
      lastSeen: json['last_seen'],
      wifiRssi: json['wifi_rssi'] ?? 0,
      ipAddress: json['ip_address'] ?? '',
    );
  }
}

class FrameInfo {
  final int id;
  final String filename;
  final String capturedAt;
  final bool motion;
  final bool analyzed;
  final String url;

  FrameInfo({
    required this.id,
    required this.filename,
    required this.capturedAt,
    this.motion = false,
    this.analyzed = false,
    required this.url,
  });

  factory FrameInfo.fromJson(Map<String, dynamic> json) {
    return FrameInfo(
      id: json['id'] ?? 0,
      filename: json['filename'] ?? '',
      capturedAt: json['captured_at'] ?? '',
      motion: json['motion'] ?? false,
      analyzed: json['analyzed'] ?? false,
      url: json['url'] ?? '',
    );
  }
}

class AnalysisResult {
  final int id;
  final String cameraId;
  final String type;
  final String result;
  final int frames;
  final int tokens;
  final String createdAt;

  AnalysisResult({
    required this.id,
    required this.cameraId,
    required this.type,
    required this.result,
    this.frames = 0,
    this.tokens = 0,
    required this.createdAt,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    return AnalysisResult(
      id: json['id'] ?? 0,
      cameraId: json['camera_id'] ?? '',
      type: json['type'] ?? '',
      result: json['result'] ?? '',
      frames: json['frames'] ?? 0,
      tokens: json['tokens'] ?? 0,
      createdAt: json['created_at'] ?? '',
    );
  }
}

class EventInfo {
  final int id;
  final String cameraId;
  final String type;
  final String description;
  final String severity;
  final String createdAt;
  final bool acknowledged;

  EventInfo({
    required this.id,
    required this.cameraId,
    required this.type,
    required this.description,
    this.severity = 'info',
    required this.createdAt,
    this.acknowledged = false,
  });

  factory EventInfo.fromJson(Map<String, dynamic> json) {
    return EventInfo(
      id: json['id'] ?? 0,
      cameraId: json['camera_id'] ?? '',
      type: json['type'] ?? '',
      description: json['description'] ?? '',
      severity: json['severity'] ?? 'info',
      createdAt: json['created_at'] ?? '',
      acknowledged: json['acknowledged'] ?? false,
    );
  }
}
