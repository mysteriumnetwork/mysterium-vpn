import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mysterium_vpn/services/discovery/block_signal.dart';

void main() {
  Headers type(String value) => Headers.fromMap({
    Headers.contentTypeHeader: [value],
  });
  final json = type('application/json; charset=utf-8');
  final html = type('text/html; charset=utf-8');
  const ours = {
    'status': 500,
    'error': {'code': '2332', 'message': 'No server'},
  };
  const cloudflare = {'status': 522, 'error_code': 522, 'cloudflare_error': true};

  for (final (name, status, headers, body, blocked, unavailable) in [
    ('our 403', 403, json, ours, false, false),
    ('our 500', 500, json, ours, false, false),
    ('our 403 in another shape', 403, json, {'message': 'denied'}, false, false),
    ('our 500 whose body was not read', 500, json, null, false, false),
    ("Cloudflare's 403", 403, json, cloudflare, true, false),
    ("Cloudflare's 522", 522, json, cloudflare, false, true),
    ("Cloudflare's 429", 429, json, cloudflare, false, false),
    ('an HTML 403', 403, html, '<html></html>', true, false),
    ('an HTML 502', 502, html, '<html></html>', false, true),
    ('a 403 without a type', 403, Headers(), null, true, false),
    ('a 451', 451, json, ours, true, false),
  ]) {
    test('$name: blocked $blocked, unavailable $unavailable', () {
      expect(blockedByResponse(status, headers, body), blocked);
      expect(unavailableResponse(status, headers, body), unavailable);
    });
  }
}
