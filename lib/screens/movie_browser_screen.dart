import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class MovieBrowserScreen extends StatefulWidget {
  const MovieBrowserScreen({super.key});
  @override
  State<MovieBrowserScreen> createState() => _MovieBrowserScreenState();
}

class _MovieBrowserScreenState extends State<MovieBrowserScreen> {
  static final Uri _root = Uri.parse('https://www.justwatch.com/');
  late final WebViewController _controller;
  int _progress = 0;
  bool _failed = false;
  String _selectedSite = 'Discover';
  static const _sites = <(String, String)>[
    ('Discover', 'https://www.justwatch.com/'),
    ('All Site Hub', 'https://www.allsitehub.site/'),
    ('Netflix', 'https://www.netflix.com/'),
    ('Prime Video', 'https://www.primevideo.com/'),
    ('Disney+', 'https://www.disneyplus.com/'),
    ('Apple TV', 'https://tv.apple.com/'),
    ('YouTube Movies', 'https://www.youtube.com/feed/storefront'),
    ('Plex', 'https://watch.plex.tv/'),
    ('Tubi', 'https://tubitv.com/'),
  ];

  bool _allowHttps(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty || uri.userInfo.isNotEmpty) return false;
    final host = uri.host.toLowerCase();
    if (host == 'localhost' || host.endsWith('.localhost') ||
        host == '0.0.0.0' || host == '::1' || host == '[::1]') return false;
    final ipv4 = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');
    if (ipv4.hasMatch(host)) {
      final p = host.split('.').map(int.parse).toList();
      if (p.any((v) => v < 0 || v > 255) || p[0] == 10 || p[0] == 127 ||
          p[0] == 0 || (p[0] == 169 && p[1] == 254) ||
          (p[0] == 172 && p[1] >= 16 && p[1] <= 31) ||
          (p[0] == 192 && p[1] == 168)) return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF10162F))
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (v) { if (mounted) setState(() => _progress = v); },
        onPageStarted: (_) { if (mounted) setState(() { _failed = false; _progress = 0; }); },
        onPageFinished: (_) async {
          await _controller.runJavaScript('''
            document.documentElement.style.userSelect = 'none';
            document.addEventListener('contextmenu', function(e) { e.preventDefault(); }, true);
            document.addEventListener('copy', function(e) { e.preventDefault(); }, true);
            document.addEventListener('cut', function(e) { e.preventDefault(); }, true);
            document.addEventListener('selectstart', function(e) { e.preventDefault(); }, true);
            document.addEventListener('click', function(e) {
              var a = e.target && e.target.closest ? e.target.closest('a[target=_blank]') : null;
              if (a) { e.preventDefault(); window.location.href = a.href; }
            }, true);
            try { window.open = function(url) { if (url) window.location.href = url; return window; }; } catch (_) {}
          ''');
          if (mounted) setState(() => _progress = 100);
        },
        onWebResourceError: (e) {
          if (e.isForMainFrame == true && mounted) setState(() => _failed = true);
        },
        onNavigationRequest: (r) => _allowHttps(r.url)
            ? NavigationDecision.navigate : NavigationDecision.prevent,
      ))
      ..loadRequest(_root);
  }

  Future<void> _back() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
    } else if (mounted) {
      Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: const Color(0xFF182044),
      foregroundColor: Colors.white,
      title: const Text('MOVIES', style: TextStyle(
        fontSize: 14, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
      leading: IconButton(onPressed: _back, icon: const Icon(Icons.arrow_back_rounded)),
      actions: [IconButton(
        tooltip: 'Reload',
        onPressed: () { setState(() => _failed = false); _controller.reload(); },
        icon: const Icon(Icons.refresh_rounded),
      )],
      bottom: _progress < 100 && !_failed
          ? PreferredSize(
              preferredSize: const Size.fromHeight(2),
              child: LinearProgressIndicator(
                value: _progress / 100, minHeight: 2,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation(Color(0xFF168BFF)),
              ))
          : null,
    ),
    body: Column(children: [
      SizedBox(
        height: 48,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          scrollDirection: Axis.horizontal,
          children: _sites.map((site) => Padding(
            padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(
              label: Text(site.$1),
              selected: _selectedSite == site.$1,
              onSelected: (_) {
                setState(() { _selectedSite = site.$1; _failed = false; });
                _controller.loadRequest(Uri.parse(site.$2));
              },
              selectedColor: const Color(0xFF5A5B9D),
              backgroundColor: const Color(0xFF202849),
              labelStyle: TextStyle(color: _selectedSite == site.$1 ? Colors.white : Colors.white70, fontSize: 10),
              side: BorderSide(color: _selectedSite == site.$1 ? Colors.white54 : Colors.white12),
            ),
          )).toList(),
        ),
      ),
      if (_selectedSite == 'All Site Hub')
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          color: const Color(0xFF3A3150),
          child: const Text(
            'Third-party directory · External links may have separate ads, sign-in and content restrictions. MMS does not host or verify linked streams.',
            style: TextStyle(color: Colors.white70, fontSize: 10, height: 1.35),
          ),
        ),
      Expanded(child: _failed
        ? Center(child: Padding(
            padding: const EdgeInsets.all(26),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.wifi_off_rounded, color: Colors.white70, size: 42),
              const SizedBox(height: 12),
              const Text('Movie discovery could not be loaded',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text('Check your connection and try again.',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () { setState(() => _failed = false); _controller.reload(); },
                icon: const Icon(Icons.refresh_rounded), label: const Text('Retry')),
            ]),
          ))
        : WebViewWidget(controller: _controller)),
    ]),
  );
}
