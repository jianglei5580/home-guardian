import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models.dart';
import 'camera_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Text('🏠 ', style: TextStyle(fontSize: 24)),
            Text('Home Guardian',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          Consumer<AppState>(
            builder: (_, state, __) => IconButton(
              icon: state.loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
              onPressed: () => state.refresh(),
            ),
          ),
        ],
      ),
      body: Consumer<AppState>(
        builder: (context, state, _) {
          if (state.error != null && state.cameras.isEmpty) {
            return _buildError(state);
          }
          return RefreshIndicator(
            onRefresh: () => state.refresh(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 统计卡片
                _buildStatsRow(state.stats),
                const SizedBox(height: 20),
                
                // 摄像头列表
                const Text('📷 摄像头',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                if (state.cameras.isEmpty)
                  _buildEmptyCard('暂无摄像头连接\n请确保ESP32-CAM已上线')
                else
                  ...state.cameras.map((c) => _buildCameraCard(context, c)),
                
                const SizedBox(height: 20),
                
                // 最近事件
                const Text('🔔 最近事件',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                if (state.events.isEmpty)
                  _buildEmptyCard('暂无事件')
                else
                  ...state.events.take(5).map((e) => _buildEventCard(e)),
                
                const SizedBox(height: 20),
                
                // 最近分析
                const Text('🧠 AI 分析记录',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                if (state.analyses.isEmpty)
                  _buildEmptyCard('暂无分析记录')
                else
                  ...state.analyses.take(5).map((a) => _buildAnalysisCard(a)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsRow(Map<String, dynamic> stats) {
    return Row(
      children: [
        _buildStatCard('摄像头', '${stats['cameras'] ?? 0}', Icons.videocam, Colors.blue),
        const SizedBox(width: 8),
        _buildStatCard('总帧数', '${stats['total_frames'] ?? 0}', Icons.photo_library, Colors.green),
        const SizedBox(width: 8),
        _buildStatCard('分析', '${stats['total_analyses'] ?? 0}', Icons.psychology, Colors.purple),
        const SizedBox(width: 8),
        _buildStatCard('事件', '${stats['total_events'] ?? 0}', Icons.notifications, Colors.orange),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text(label,
                  style: TextStyle(fontSize: 11, color: Colors.grey[400])),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraCard(BuildContext context, CameraInfo camera) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CameraDetailScreen(camera: camera),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // 状态指示灯
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: camera.isOnline ? Colors.green : Colors.red,
                  shape: BoxShape.circle,
                  boxShadow: camera.isOnline
                      ? [BoxShadow(color: Colors.green.withOpacity(0.5), blurRadius: 8)]
                      : null,
                ),
              ),
              const SizedBox(width: 16),
              
              // 摄像头信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(camera.name,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      camera.isOnline ? '在线 | WiFi: ${camera.wifiRssi}dBm' : '离线',
                      style: TextStyle(color: Colors.grey[400], fontSize: 13),
                    ),
                  ],
                ),
              ),
              
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEventCard(EventInfo event) {
    IconData icon;
    Color color;
    switch (event.severity) {
      case 'warning':
        icon = Icons.warning_amber;
        color = Colors.orange;
        break;
      case 'alert':
        icon = Icons.error;
        color = Colors.red;
        break;
      default:
        icon = Icons.info_outline;
        color = Colors.blue;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(event.description, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(event.createdAt,
            style: TextStyle(fontSize: 12, color: Colors.grey[500])),
        dense: true,
      ),
    );
  }

  Widget _buildAnalysisCard(AnalysisResult analysis) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.psychology, color: Colors.purple),
        title: Text(analysis.result, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${analysis.cameraId} | ${analysis.frames}帧 | ${analysis.createdAt}',
          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
        ),
        dense: true,
      ),
    );
  }

  Widget _buildEmptyCard(String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(message,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[500])),
        ),
      ),
    );
  }

  Widget _buildError(AppState state) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('无法连接服务器', style: TextStyle(fontSize: 18)),
          const SizedBox(height: 8),
          Text(state.error ?? '', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => state.refresh(),
            icon: const Icon(Icons.refresh),
            label: const Text('重试'),
          ),
        ],
      ),
    );
  }
}
