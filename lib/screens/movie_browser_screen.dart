import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// MMS Movie gateway for the user's selected third-party AllSiteHub destination.
/// MMS embeds the site only; it does not host, extract or bypass protected media.
class MovieBrowserScreen extends StatefulWidget {
  const MovieBrowserScreen({super.key});

  @override
  State<MovieBrowserScreen> createState() => _MovieBrowserScreenState();
}

class _MovieBrowserScreenState extends State<MovieBrowserScreen> {
  static final Uri _destination =
      Uri.parse('https://www.allsitehub.site/Animate');

  late final WebViewController _controller;
  int _progress = 0;
  bool _failed = false;

  bool _allowsNavigation(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return false;
    }
    final host = uri.host.toLowerCase();
    if (host == 'localhost' ||
        host.endsWith('.localhost') ||
        host == '127.0.0.1' ||
        host == '0.0.0.0' ||
        host == '::1' ||
        host == '[::1]') {
      return false;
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
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
        onPageStarted: (_) {
          if (mounted) setState(() {
            _failed = false;
            _progress = 0;
          });
        },
        onPageFinished: (_) async {
          // Keep target=_blank/window.open navigation inside this WebView.
          // This does not extract media URLs or bypass site playback controls.
          try {
            await _controller.runJavaScript('''
              try {
                window.open = function(url) {
                  if (url) window.location.href = url;
                  return window;
                };
                document.addEventListener('click', function(event) {
                  var link = event.target && event.target.closest
                    ? event.target.closest('a[target="_blank"]') : null;
                  if (link) {
                    event.preventDefault();
                    window.location.href = link.href;
                  }
                }, true);
              } catch (_) {}
            ''');
          } catch (_) {
            // Some pages disallow script injection; normal navigation remains.
          }
          if (mounted) setState(() => _progress = 100);
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame == true && mounted) {
            setState(() => _failed = true);
          }
        },
        onNavigationRequest: (request) => _allowsNavigation(request.url)
            ? NavigationDecision.navigate
            : NavigationDecision.prevent,
      ))
      ..loadRequest(_destination);
  }

  Future<void> _back() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
    } else if (mounted) {
      Navigator.maybePop(context);
    }
  }

  void _reload() {
    setState(() {
      _failed = false;
      _progress = 0;
    });
    _controller.reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(
      backgroundColor: const Color(0xB8182044),
      foregroundColor: Colors.white,
      elevation: 0,
      title: const Text(
        'ALL SITE HUB',
        style: TextStyle(
          fontSize: 13,
          letterSpacing: 1.7,
          fontWeight: FontWeight.w900,
        ),
      ),
      leading: IconButton(
        tooltip: 'Back',
        onPressed: _back,
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      actions: [
        IconButton(
          tooltip: 'Reload All Site Hub',
          onPressed: _reload,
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
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF9FEAFF),
                ),
              ),
            )
          : null,
    ),
    body: _failed
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.wifi_off_rounded,
                    color: Colors.white70,
                    size: 42,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'All Site Hub could not be loaded',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Check your connection or try again. Content, sign-in, '
                    'ads and playback availability are controlled by the '
                    'third-party site.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          )
        : WebViewWidget(controller: _controller),
  );
}
