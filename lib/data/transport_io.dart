import 'dart:convert';
import 'dart:io';

Future<String> fetchText(Uri url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
  try {
    return await (() async {
      final request = await client.getUrl(url);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'GBIF mengembalikan HTTP ${response.statusCode}.',
          uri: url,
        );
      }
      return utf8.decoder.bind(response).join();
    })()
        .timeout(const Duration(seconds: 9));
  } finally {
    client.close(force: true);
  }
}
