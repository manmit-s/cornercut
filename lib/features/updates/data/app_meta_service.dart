import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cornercut/features/updates/domain/app_meta.dart';

/// Lightweight HTTPS fetcher for the static `meta.json` manifest.
///
/// Uses Dart's built-in [HttpClient] with a strict timeout and size cap so
/// CornerCut requires zero extra HTTP dependencies and never stalls offline.
class AppMetaService {
  static const Duration _timeout = Duration(seconds: 4);
  static const int _maxBytes = 64 * 1024;

  final String url;

  const AppMetaService({this.url = kDefaultMetaUrl});

  /// Fetches raw manifest JSON text, or returns `null` on any network, HTTP,
  /// timeout, or validation failure.
  Future<String?> fetchRawJson() async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      return null;
    }

    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(uri).timeout(_timeout);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != HttpStatus.ok) {
        return null;
      }

      final bytes = <int>[];
      await for (final chunk in response.timeout(_timeout)) {
        bytes.addAll(chunk);
        if (bytes.length > _maxBytes) {
          return null;
        }
      }
      final body = utf8.decode(bytes);
      return AppMeta.tryParse(body) == null ? null : body;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
