import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/app_state.dart';
import '../api_service.dart';
import '../models.dart';

class CameraDetailScreen extends StatefulWidget {
  final CameraInfo camera;

  const CameraDetailScreen({super.key, required this.camera});

  @override
  State<CameraDetailScreen> createState() => _CameraDetailScreenState();
}

class _CameraDetailScreenState extends State<CameraDetailScreen> {
  final _api = ApiService();
  final _questionController = TextEditingController();
  
  List<FrameInfo> frames = [];
  String? aiResponse;
  bool analyzing = false;
  bool asking = false;

  @override
  void initState() {
    super.initState();
    _loadFrames();
  }

  Future<void> _loadFrames() async {
    try {
      final result = await _api.getFrames(widget.camera.cameraId, limit: 30);
      setState(() => frames = result);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.camera.name),
        actions: [
          // AI 分析按钮
          IconButton(
            icon: analyzing
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.psychology),
            tooltip: 'AI 分析',
            onPressed: analyzing ? null : _analyze,
          ),
        ],
      ),
      body: ListView(
        children: [
          // 实时画面
          _buildLiveView(),
          
          // AI 提问区
          _buildAskSection(),
          
          // AI 回答
          if (aiResponse != null) _buildAiResponse(),
          
          // 历史帧
          _buildFrameHistory(),
        ],
      ),
    );
  }

  Widget _buildLiveView() {
    return Container(
      height: 280,
      color: Colors.black,
      child: Stack(
        children: [
          // 最新帧
          Center(
            child: CachedNetworkImage(
              imageUrl: _api.getLatestFrameUrl(widget.camera.cameraId),
              fit: BoxFit.contain,
              placeholder: (_, __) => const Center(
                child: CircularProgressIndicator(),
              ),
              errorWidget: (_, __, ___) => const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.videocam_off, size: 48, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('无画面', style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ),
          
          // 状态栏
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(
                      color: widget.camera.isOnline ? Colors.green : Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.camera.isOnline ? 'LIVE' : 'OFFLINE',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          
          // 刷新按钮
          Positioned(
            bottom: 8,
            right: 8,
            child: FloatingActionButton.small(
              onPressed: () => setState(() {}),  // 触发重建刷新图片
              child: const Icon(Icons.refresh),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAskSection() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _questionController,
              decoration: InputDecoration(
                hintText: '问点什么... 例如"家里有人吗？"',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12,
                ),
                prefixIcon: const Icon(Icons.chat_bubble_outline),
              ),
              onSubmitted: (_) => _askQuestion(),
            ),
          ),
          const SizedBox(width: 8),
          FloatingActionButton(
            mini: true,
            onPressed: asking ? null : _askQuestion,
            child: asking
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send),
          ),
        ],
      ),
    );
  }

  Widget _buildAiResponse() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: const Color(0xFF1A237E).withOpacity(0.3),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.psychology, color: Colors.purple, size: 20),
                SizedBox(width: 8),
                Text('AI 分析',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purple)),
              ],
            ),
            const SizedBox(height: 8),
            Text(aiResponse!, style: const TextStyle(height: 1.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildFrameHistory() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('📸 历史抓拍',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          
          if (frames.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('暂无历史帧', style: TextStyle(color: Colors.grey)),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: frames.length,
              itemBuilder: (context, index) {
                final frame = frames[index];
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl: '${_api.getFrameImageUrl(frame.id)}',
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: Colors.grey[900],
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                      ),
                    ),
                    if (frame.motion)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.directions_run, size: 14, color: Colors.white),
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Future<void> _analyze() async {
    setState(() => analyzing = true);
    final state = context.read<AppState>();
    final result = await state.triggerAnalysis(widget.camera.cameraId);
    setState(() {
      aiResponse = result;
      analyzing = false;
    });
  }

  Future<void> _askQuestion() async {
    final question = _questionController.text.trim();
    if (question.isEmpty) return;
    
    setState(() => asking = true);
    final state = context.read<AppState>();
    final result = await state.askQuestion(widget.camera.cameraId, question);
    setState(() {
      aiResponse = result;
      asking = false;
    });
    _questionController.clear();
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }
}
