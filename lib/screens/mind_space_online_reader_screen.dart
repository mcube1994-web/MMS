import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

const _readerInk = Color(0xFFF9F7FF);
const _readerMuted = Color(0xFFD7D7F2);

class MindSpaceOnlineReaderScreen extends StatefulWidget {
  const MindSpaceOnlineReaderScreen({
    super.key,
    required this.bookTitle,
    required this.sourceUrl,
    required this.sourceEdition,
  });

  final String bookTitle;
  final String sourceUrl;
  final String sourceEdition;

  @override
  State<MindSpaceOnlineReaderScreen> createState() =>
      _MindSpaceOnlineReaderScreenState();
}

class _MindSpaceOnlineReaderScreenState
    extends State<MindSpaceOnlineReaderScreen> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _failed = false;
  String? _failureMessage;

  static const _allowedHosts = <String>{
    'hreem.cc',
    'ebible.org',
    'suttacentral.net',
    'quran.com',
  };

  bool _allowedSource(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) return false;
    return _allowedHosts.contains(uri.host.toLowerCase());
  }

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF11152D))
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (value) {
          if (mounted) setState(() => _progress = value);
        },
        onPageStarted: (_) {
          if (mounted) setState(() { _failed = false; _progress = 0; _failureMessage = null; });
        },
        onPageFinished: (_) {
          if (mounted) setState(() => _progress = 100);
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame == true && mounted) {
            setState(() {
              _failed = true;
              _failureMessage = error.description;
            });
          }
        },
        onNavigationRequest: (request) => _allowedSource(request.url)
            ? NavigationDecision.navigate
            : NavigationDecision.prevent,
      ))
      ..loadRequest(Uri.parse(widget.sourceUrl));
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
    backgroundColor: const Color(0xFF11152D),
    appBar: AppBar(
      backgroundColor: const Color(0xFF191D3B),
      foregroundColor: _readerInk,
      elevation: 0,
      leading: IconButton(onPressed: _back, icon: const Icon(Icons.arrow_back_rounded)),
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.bookTitle, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        Text(widget.sourceEdition, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _readerMuted, fontSize: 9)),
      ]),
      actions: [
        IconButton(
          tooltip: 'Reload edition',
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
              valueColor: const AlwaysStoppedAnimation(Color(0xFFBDA8FF)),
            ))
        : null,
    ),
    body: _failed
      ? Center(child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.menu_book_rounded, color: _readerMuted, size: 42),
            const SizedBox(height: 12),
            const Text('This online edition could not be loaded',
              style: TextStyle(color: _readerInk, fontWeight: FontWeight.w700)),
            const SizedBox(height: 7),
            Text(_failureMessage ?? 'Check your connection and try again.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _readerMuted, fontSize: 11)),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () { setState(() => _failed = false); _controller.reload(); },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ]),
        ))
      : WebViewWidget(controller: _controller),
  );
}
