import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class AnimeBrowserScreen extends StatefulWidget {
  const AnimeBrowserScreen({super.key, this.initialSite = 'Crunchyroll'});
  final String initialSite;

  @override
  State<AnimeBrowserScreen> createState() => _AnimeBrowserScreenState();
}

class _AnimeBrowserScreenState extends State<AnimeBrowserScreen> {
  late final Uri _root;
  late final WebViewController _controller;
  int _progress = 0;
  bool _failed = false;
  late String _selectedSite;
  static const _sites = <(String, String)>[
    ('Crunchyroll', 'https://www.crunchyroll.com/'),
    ('All Site Hub', 'https://www.allsitehub.site/'),
    ('Netflix', 'https://www.netflix.com/browse/genre/7424'),
    ('Prime Video', 'https://www.primevideo.com/'),
    ('MANGA Plus', 'https://mangaplus.shueisha.co.jp/'),
    ('Muse Asia', 'https://www.youtube.com/@MuseAsia'),
    ('Ani-One Asia', 'https://www.youtube.com/@AniOneAsia'),
  ];

  bool _isSafeHttps(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      return false;
    }
    final host = uri.host.toLowerCase();
    if (host == 'localhost' || host.endsWith('.localhost') ||
        host == '0.0.0.0' || host == '::1' || host == '[::1]') {
      return false;
    }
    final ipv4 = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');
    if (ipv4.hasMatch(host)) {
      final parts = host.split('.').map(int.parse).toList();
      if (parts.any((part) => part < 0 || part > 255)) return false;
      if (parts[0] == 10 || parts[0] == 127 || parts[0] == 0 ||
          (parts[0] == 169 && parts[1] == 254) ||
          (parts[0] == 172 && parts[1] >= 16 && parts[1] <= 31) ||
          (parts[0] == 192 && parts[1] == 168)) {
        return false;
      }
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    final initial = _sites.firstWhere(
      (site) => site.$1 == widget.initialSite,
      orElse: () => _sites.first,
    );
    _selectedSite = initial.$1;
    _root = Uri.parse(initial.$2);
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF10162F))
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
        onPageStarted: (_) {
          if (mounted) setState(() { _failed = false; _progress = 0; });
        },
        onPageFinished: (_) async {
          await _controller.runJavaScript('''
            document.documentElement.style.webkitUserSelect = 'none';
            document.documentElement.style.userSelect = 'none';
            document.addEventListener('contextmenu', function(e) { e.preventDefault(); }, true);
            document.addEventListener('copy', function(e) { e.preventDefault(); }, true);
            document.addEventListener('cut', function(e) { e.preventDefault(); }, true);
            document.addEventListener('selectstart', function(e) { e.preventDefault(); }, true);
            document.addEventListener('click', function(e) {
              var link = e.target && e.target.closest ? e.target.closest('a[target=_blank]') : null;
              if (link) { e.preventDefault(); window.location.href = link.href; }
            }, true);
            try { window.open = function(url) { if (url) window.location.href = url; return window; }; } catch (_) {}
          ''');
          if (mounted) setState(() { _progress = 100; });
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame == true && mounted) {
            setState(() => _failed = true);
          }
        },
        onNavigationRequest: (request) {
          return _isSafeHttps(request.url)
              ? NavigationDecision.navigate
              : NavigationDecision.prevent;
        },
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
      title: Text(_selectedSite == 'All Site Hub' ? 'MOVIES · ALL SITE HUB' : 'ANIME', style: const TextStyle(
        fontSize: 14, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: _back,
      ),
      actions: [
        IconButton(
          tooltip: 'Reload',
          onPressed: () { setState(() => _failed = false); _controller.reload(); },
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      bottom: _progress < 100 && !_failed
          ? PreferredSize(
              preferredSize: const Size.fromHeight(2),
              child: LinearProgressIndicator(
                value: _progress / 100,
                minHeight: 2,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation(Color(0xFF168BFF)),
              ),
            )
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
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.wifi_off_rounded, color: Colors.white70, size: 42),
              const SizedBox(height: 12),
              const Text('Anime discovery and streaming could not be loaded',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              const Text('Check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () { setState(() => _failed = false); _controller.reload(); },
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ]),
          ))
        : WebViewWidget(controller: _controller)),
    ]),
  );
}
