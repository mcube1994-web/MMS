import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../audio/mms_video_library_bridge.dart';

class MmsVideoLibraryScreen extends StatefulWidget {
  const MmsVideoLibraryScreen({super.key});

  @override
  State<MmsVideoLibraryScreen> createState() => _MmsVideoLibraryScreenState();
}

class _MmsVideoLibraryScreenState extends State<MmsVideoLibraryScreen> {
  final _library = MmsVideoLibraryBridge();
  late Future<List<MmsVideoTrack>> _videos;

  @override
  void initState() {
    super.initState();
    _videos = _library.scanLocalVideos();
  }

  void _refresh() {
    setState(() => _videos = _library.scanLocalVideos());
  }

  String _duration(Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      title: const Text('LOCAL VIDEO LIBRARY'),
      actions: [IconButton(
        tooltip: 'Refresh videos',
        onPressed: _refresh,
        icon: const Icon(Icons.refresh_rounded),
      )],
    ),
    body: FutureBuilder<List<MmsVideoTrack>>(
      future: _videos,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.video_library_outlined, color: Colors.white70, size: 42),
              const SizedBox(height: 12),
              const Text('Video access is unavailable',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text('Allow video library access in Android Settings, then refresh.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: _refresh,
                icon: const Icon(Icons.refresh), label: const Text('Try again')),
            ]),
          ));
        }
        final videos = snapshot.data ?? const <MmsVideoTrack>[];
        if (videos.isEmpty) {
          return const Center(child: Padding(
            padding: EdgeInsets.all(28),
            child: Text('No local videos were found on this device.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70)),
          ));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
          itemCount: videos.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final video = videos[index];
            return Material(
              color: Colors.white.withOpacity(.065),
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                leading: Container(
                  width: 54, height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8BCBFF).withOpacity(.13),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.play_circle_fill_rounded,
                    color: Color(0xFF9FEAFF), size: 30),
                ),
                title: Text(video.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${_duration(video.duration)} · ${(video.sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB',
                  style: const TextStyle(color: Colors.white60, fontSize: 11)),
                trailing: const Icon(Icons.play_arrow_rounded, color: Colors.white70),
                onTap: () => Navigator.push(context, MaterialPageRoute<void>(
                  builder: (_) => _MmsLocalVideoPlayerScreen(video: video),
                )),
              ),
            );
          },
        );
      },
    ),
  );
}

class _MmsLocalVideoPlayerScreen extends StatefulWidget {
  const _MmsLocalVideoPlayerScreen({required this.video});
  final MmsVideoTrack video;
  @override
  State<_MmsLocalVideoPlayerScreen> createState() => _MmsLocalVideoPlayerScreenState();
}

class _MmsLocalVideoPlayerScreenState extends State<_MmsLocalVideoPlayerScreen> {
  late final VideoPlayerController _controller;
  String? _error;
  double _speed = 1.0;
  bool _immersive = true;
  bool _controls = true;
  bool _crop = false;
  bool _enhance = false;
  double _brightness = 0.08;
  double _contrast = 1.12;
  double _saturation = 1.10;

  ColorFilter _enhancementFilter() {
    if (!_enhance) return const ColorFilter.mode(Colors.transparent, BlendMode.dst);
    final c = _contrast, sat = _saturation;
    final b = 255 * (0.5 - 0.5 * c + _brightness);
    const r = 0.2126, g = 0.7152, bl = 0.0722;
    final sr = (1 - sat) * r, sg = (1 - sat) * g, sb = (1 - sat) * bl;
    return ColorFilter.matrix(<double>[
      (sr + sat) * c, sg * c, sb * c, 0, b,
      sr * c, (sg + sat) * c, sb * c, 0, b,
      sr * c, sg * c, (sb + sat) * c, 0, b,
      0, 0, 0, 1, 0,
    ]);
  }

  void _toggleEnhance() => setState(() => _enhance = !_enhance);

  Future<void> _showPictureControls() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF101722),
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, updateSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('PICTURE ENHANCEMENT',
              style: TextStyle(color: Color(0xFF9FEAFF), letterSpacing: 1.5, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            for (final item in <(String, double, double, double)>[
              ('Brightness', _brightness, -0.15, 0.35),
              ('Contrast', _contrast, 0.75, 1.5),
              ('Saturation', _saturation, 0.0, 1.6),
            ])
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(item.$1, style: const TextStyle(color: Colors.white))),
                  Text(item.$2.toStringAsFixed(2), style: const TextStyle(color: Colors.white70)),
                ]),
                Slider(
                  value: item.$2.clamp(item.$3, item.$4).toDouble(),
                  min: item.$3, max: item.$4,
                  activeColor: const Color(0xFF9FEAFF),
                  onChanged: (value) {
                    setState(() {
                      if (item.$1 == 'Brightness') _brightness = value;
                      if (item.$1 == 'Contrast') _contrast = value;
                      if (item.$1 == 'Saturation') _saturation = value;
                      _enhance = true;
                    });
                    updateSheet(() {});
                  },
                ),
              ]),
            Align(alignment: Alignment.centerRight, child: TextButton(
              onPressed: () {
                setState(() { _brightness = 0; _contrast = 1; _saturation = 1; _enhance = false; });
                updateSheet(() {});
              },
              child: const Text('RESET TO ORIGINAL'),
            )),
          ]),
        ),
      ),
    );
  }

  String _clock(Duration d) {
    final h=d.inHours;
    final m=d.inMinutes.remainder(60).toString().padLeft(2,'0');
    final s=d.inSeconds.remainder(60).toString().padLeft(2,'0');
    return h>0 ? h.toString()+':'+m+':'+s : m+':'+s;
  }

  Future<void> _immersiveMode(bool enabled) async {
    if (!mounted) return;
    setState(() => _immersive=enabled);
    await SystemChrome.setEnabledSystemUIMode(
      enabled ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(enabled
      ? const [DeviceOrientation.landscapeLeft,DeviceOrientation.landscapeRight]
      : const [DeviceOrientation.portraitUp,DeviceOrientation.landscapeLeft,DeviceOrientation.landscapeRight]);
  }

  Future<void> _seek(int seconds) async {
    var target=_controller.value.position+Duration(seconds:seconds);
    if (target<Duration.zero) target=Duration.zero;
    if (target>_controller.value.duration) target=_controller.value.duration;
    await _controller.seekTo(target);
  }

  @override
  void initState() {
    super.initState();
    _controller=VideoPlayerController.contentUri(Uri.parse(widget.video.uri));
    _controller.addListener(_refresh);
    _controller.initialize().then((_) async {
      if (!mounted) return;
      setState(() {});
      await _controller.play();
      await _immersiveMode(true);
    }).catchError((Object e) { if(mounted) setState(()=>_error=e.toString()); });
  }

  void _refresh() { if(mounted) setState((){}); }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    _controller.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    super.dispose();
  }

  Widget _surface() {
    final size=_controller.value.size;
    final ratio=_controller.value.aspectRatio>0 ? _controller.value.aspectRatio : 16/9;
    if (!_crop) return Center(child:AspectRatio(aspectRatio:ratio,child:ColorFiltered(colorFilter:_enhancementFilter(),child:VideoPlayer(_controller))));
    return ClipRect(child:SizedBox.expand(child:FittedBox(
      fit:BoxFit.cover,
      child:SizedBox(width:size.width,height:size.height,child:ColorFiltered(colorFilter:_enhancementFilter(),child:VideoPlayer(_controller))),
    )));
  }

  @override
  Widget build(BuildContext context) {
    final v=_controller.value;
    final dur=v.duration;
    final pos=v.position>dur ? dur : v.position;
    final fraction=dur.inMilliseconds<=0 ? 0.0 :
      (pos.inMilliseconds/dur.inMilliseconds).clamp(0.0,1.0).toDouble();
    return PopScope(
      onPopInvokedWithResult:(didPop,result) {
        if(didPop) {
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
          SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
        }
      },
      child:Scaffold(
        backgroundColor:const Color(0xFF020306),
        body:_error!=null
          ? Center(child:Padding(padding:const EdgeInsets.all(24),
              child:Text('Cannot play this video: '+_error!,
                textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70))))
          : !v.isInitialized
            ? const Center(child:CircularProgressIndicator(color:Color(0xFF9FEAFF)))
            : GestureDetector(
                behavior:HitTestBehavior.opaque,
                onTap:()=>setState(()=>_controls=!_controls),
                child:Stack(fit:StackFit.expand,children:[
                  Center(child:_surface()),
                  if(_controls) ...[
                    const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(
                      begin:Alignment.topCenter,end:Alignment.bottomCenter,
                      colors:[Color(0xCC000000),Colors.transparent,Colors.transparent,Color(0xD9000000)],
                      stops:[0,.24,.62,1]))),
                    SafeArea(child:Column(children:[
                      Row(children:[
                        IconButton(onPressed:()=>Navigator.pop(context),
                          icon:const Icon(Icons.arrow_back_rounded,color:Colors.white)),
                        const Icon(Icons.local_movies_rounded,color:Color(0xFF9FEAFF),size:19),
                        const SizedBox(width:8),
                        const Text('MMS CINEMA',style:TextStyle(color:Color(0xFF9FEAFF),
                          fontSize:11,letterSpacing:2,fontWeight:FontWeight.w900)),
                        const Spacer(),
                        PopupMenuButton<double>(
                          initialValue:_speed,color:const Color(0xFF171B24),
                          onSelected:(s) async {setState(()=>_speed=s);await _controller.setPlaybackSpeed(s);},
                          itemBuilder:(_)=>const [
                            PopupMenuItem(value:.5,child:Text('0.5×')),
                            PopupMenuItem(value:.75,child:Text('0.75×')),
                            PopupMenuItem(value:1,child:Text('Normal · 1×')),
                            PopupMenuItem(value:1.25,child:Text('1.25×')),
                            PopupMenuItem(value:1.5,child:Text('1.5×')),
                            PopupMenuItem(value:2,child:Text('2×')),
                          ],
                          child:Padding(padding:const EdgeInsets.all(12),
                            child:Text(_speed.toString()+'×',style:const TextStyle(color:Colors.white))),
                        ),
                        IconButton(
                          tooltip:'Picture controls',
                          onPressed:_showPictureControls,
                          icon:const Icon(Icons.tune_rounded,color:Colors.white)),
                        TextButton.icon(
                          onPressed:_toggleEnhance,
                          icon:Icon(Icons.auto_awesome_rounded,color:_enhance?const Color(0xFF9FEAFF):Colors.white,size:17),
                          label:Text(_enhance?'ENHANCE ON':'ENHANCE MODE',
                            style:TextStyle(color:_enhance?const Color(0xFF9FEAFF):Colors.white,fontSize:10,fontWeight:FontWeight.w900)),
                          style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:8)),
                        ),
                        IconButton(
                          tooltip:_crop?'Fit original frame':'Fill screen (crop edges)',
                          onPressed:()=>setState(()=>_crop=!_crop),
                          icon:Icon(_crop?Icons.fit_screen_rounded:Icons.crop_16_9_rounded,color:Colors.white)),
                        IconButton(
                          tooltip:_immersive?'Exit immersive':'Immersive cinema',
                          onPressed:()=>_immersiveMode(!_immersive),
                          icon:Icon(_immersive?Icons.fullscreen_exit_rounded:Icons.fullscreen_rounded,color:Colors.white)),
                      ]),
                      const Spacer(),
                      Row(mainAxisAlignment:MainAxisAlignment.center,children:[
                        IconButton(onPressed:()=>_seek(-10),
                          icon:const Icon(Icons.replay_10_rounded,color:Colors.white,size:36)),
                        const SizedBox(width:22),
                        IconButton(
                          onPressed:()=>v.isPlaying?_controller.pause():_controller.play(),
                          icon:Icon(v.isPlaying?Icons.pause_circle_filled_rounded:Icons.play_circle_fill_rounded,
                            color:Colors.white,size:68)),
                        const SizedBox(width:22),
                        IconButton(onPressed:()=>_seek(10),
                          icon:const Icon(Icons.forward_10_rounded,color:Colors.white,size:36)),
                      ]),
                      const Spacer(),
                      Padding(padding:const EdgeInsets.fromLTRB(22,0,22,14),
                        child:Column(mainAxisSize:MainAxisSize.min,children:[
                          Row(children:[
                            Text(_clock(pos),style:const TextStyle(color:Colors.white,fontSize:11)),
                            const Spacer(),
                            Text(_clock(dur),style:const TextStyle(color:Colors.white70,fontSize:11)),
                          ]),
                          SliderTheme(data:SliderTheme.of(context).copyWith(
                            trackHeight:3,activeTrackColor:const Color(0xFF9FEAFF),
                            inactiveTrackColor:Colors.white24,thumbColor:Colors.white),
                            child:Slider(value:fraction,onChanged:(f){
                              _controller.seekTo(Duration(milliseconds:(dur.inMilliseconds*f).round()));
                            })),
                          Row(children:[
                            Expanded(child:Text(widget.video.title,maxLines:1,overflow:TextOverflow.ellipsis,
                              style:const TextStyle(color:Colors.white70,fontSize:12,fontWeight:FontWeight.w600))),
                            if (_enhance) const Padding(padding:EdgeInsets.only(right:10),child:Text('ENHANCED',style:TextStyle(color:Color(0xFF9FEAFF),fontSize:9,letterSpacing:1.2,fontWeight:FontWeight.w800))),
                            const Text('CINEMA MODE',style:TextStyle(color:Color(0xFF9FEAFF),
                              fontSize:9,letterSpacing:1.5,fontWeight:FontWeight.w800)),
                          ]),
                        ])),
                    ])),
                  ],
                ]),
              ),
      ),
    );
  }
}
