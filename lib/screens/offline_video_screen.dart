import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

class OfflineVideoScreen extends StatefulWidget {
  const OfflineVideoScreen({super.key});

  @override
  State<OfflineVideoScreen> createState() => _OfflineVideoScreenState();
}

class _OfflineVideoScreenState extends State<OfflineVideoScreen> {
  static const _channel = MethodChannel('com.thecube/video_library');
  List<Map<String, dynamic>> _videos = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('scanLocalVideos');
      final videos = (result ?? const []).whereType<Map>().map(
        (item) => Map<String, dynamic>.from(item),
      ).toList();
      if (mounted) setState(() { _videos = videos; _loading = false; });
    } on PlatformException catch (error) {
      if (mounted) setState(() { _error = error.message ?? 'Video access is unavailable.'; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = 'Could not read videos from this device.'; _loading = false; });
    }
  }

  String _duration(dynamic raw) {
    final ms = (raw as num?)?.toInt() ?? 0;
    final seconds = ms ~/ 1000;
    final hours = seconds ~/ 3600;
    final minutes = (seconds ~/ 60) % 60;
    final remain = seconds % 60;
    return hours > 0
        ? '$hours:${minutes.toString().padLeft(2, '0')}:${remain.toString().padLeft(2, '0')}'
        : '${seconds ~/ 60}:${remain.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF090D1E),
    appBar: AppBar(
      backgroundColor: const Color(0xFF151B38),
      foregroundColor: Colors.white,
      title: const Text('OFFLINE VIDEOS', style: TextStyle(fontSize: 14, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
      actions: [IconButton(onPressed: _scan, icon: const Icon(Icons.refresh_rounded), tooltip: 'Rescan')],
    ),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : _error != null
        ? Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.video_library_outlined, color: Colors.white70, size: 46),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 14),
              FilledButton.icon(onPressed: _scan, icon: const Icon(Icons.refresh), label: const Text('Try again')),
            ]),
          ))
        : _videos.isEmpty
          ? const Center(child: Text('No videos found on this device.', style: TextStyle(color: Colors.white70)))
          : ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: _videos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final video = _videos[index];
                return ListTile(
                  tileColor: Colors.white.withOpacity(.07),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  leading: const CircleAvatar(backgroundColor: Color(0x443F6CEB), child: Icon(Icons.play_arrow_rounded, color: Colors.white)),
                  title: Text(video['title']?.toString() ?? 'Video', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  subtitle: Text('${_duration(video['durationMs'])}  ·  ${_size(video['sizeBytes'])}', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                  onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                    builder: (_) => _OfflineVideoPlayer(video: video),
                  )),
                );
              },
            ),
  );

  String _size(dynamic raw) {
    final bytes = (raw as num?)?.toDouble() ?? 0;
    if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _OfflineVideoPlayer extends StatefulWidget {
  const _OfflineVideoPlayer({required this.video});
  final Map<String, dynamic> video;

  @override
  State<_OfflineVideoPlayer> createState() => _OfflineVideoPlayerState();
}

class _OfflineVideoPlayerState extends State<_OfflineVideoPlayer> {
  VideoPlayerController? _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final uri = Uri.tryParse(widget.video['uri']?.toString() ?? '');
    if (uri == null || uri.scheme != 'content') {
      setState(() => _error = 'This video URI is invalid.');
      return;
    }
    final controller = VideoPlayerController.contentUri(uri);
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(false);
      if (mounted) setState(() {});
      await controller.play();
    } catch (_) {
      if (mounted) setState(() => _error = 'This video format could not be played.');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white,
        title: Text(widget.video['title']?.toString() ?? 'Video', maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: Center(
        child: _error != null
          ? Text(_error!, style: const TextStyle(color: Colors.white70))
          : controller == null || !controller.value.isInitialized
            ? const CircularProgressIndicator()
            : AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: Stack(alignment: Alignment.bottomCenter, children: [
                  VideoPlayer(controller),
                  Container(
                    color: Colors.black54,
                    child: Row(children: [
                      IconButton(
                        color: Colors.white,
                        onPressed: () => setState(() {
                          controller.value.isPlaying ? controller.pause() : controller.play();
                        }),
                        icon: Icon(controller.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                      ),
                      Expanded(child: VideoProgressIndicator(controller, allowScrubbing: true, colors: const VideoProgressColors(playedColor: Color(0xFFE879F9)))),
                    ]),
                  ),
                ]),
              ),
      ),
    );
  }
}
