import 'dart:convert';

/// MusicAPI hosted YouTube Music connection flow.
///
/// The Android app may open [authorizationUri] in a browser/custom tab.
/// The callback's data64 payload is untrusted until the Mms backend verifies
/// it with MusicAPI. Never call /api/{uuid}/... with Basic credentials from
/// this client; the client secret belongs only on the backend.
class MusicApiYoutubeAuth {
  MusicApiYoutubeAuth({
    this.accountSlug = 'you',
    required this.returnUrl,
  });

  final String accountSlug;
  final Uri returnUrl;

  Uri get authorizationUri => Uri.https(
        'app.musicapi.com',
        '/$accountSlug/youtube/auth',
        {'returnUrl': returnUrl.toString()},
      );

  /// Parses the callback shape for transport to Mms's backend.
  /// This is NOT proof of authentication; backend verification is mandatory.
  YoutubeAuthCallback? parseUnverifiedCallback(Uri callbackUri) {
    if (callbackUri.scheme != returnUrl.scheme ||
        callbackUri.host != returnUrl.host ||
        callbackUri.path != returnUrl.path) {
      return null;
    }

    final encoded = callbackUri.queryParameters['data64'];
    if (encoded == null || encoded.isEmpty) return null;

    try {
      final normalized = base64.normalize(encoded);
      final decoded = utf8.decode(base64.decode(normalized));
      final json = jsonDecode(decoded);
      if (json is! Map<String, dynamic>) return null;

      final auth = json['authModel'];
      final integration = json['integration'];
      final uuid = json['integrationUserUUID'];
      if (auth is! Map || integration is! Map) return null;
      if (integration['type'] != 'youtube') return null;

      return YoutubeAuthCallback(
        integrationUserUuid: uuid is String ? uuid : null,
        status: auth['status'] is String ? auth['status'] as String : 'error',
        error: auth['error']?.toString(),
        errorType: auth['errorType']?.toString(),
        rawPayload: Map<String, dynamic>.from(json),
      );
    } catch (_) {
      return null;
    }
  }
}

class YoutubeAuthCallback {
  const YoutubeAuthCallback({
    required this.integrationUserUuid,
    required this.status,
    required this.error,
    required this.errorType,
    required this.rawPayload,
  });

  final String? integrationUserUuid;
  final String status;
  final String? error;
  final String? errorType;
  final Map<String, dynamic> rawPayload;

  bool get reportsSuccess =>
      status == 'success' &&
      integrationUserUuid != null &&
      integrationUserUuid!.isNotEmpty;
}
