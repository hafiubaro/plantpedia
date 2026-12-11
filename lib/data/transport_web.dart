import 'dart:js_interop';

@JS('fetch')
external JSPromise<_Response> _fetch(JSString url);

extension type _Response(JSObject _) implements JSObject {
  external bool get ok;
  external JSPromise<JSString> text();
}

Future<String> fetchText(Uri uri) async {
  final response = await _fetch(uri.toString().toJS)
      .toDart
      .timeout(const Duration(seconds: 12));
  if (!response.ok) throw const FormatException('Sumber foto tidak tersedia.');
  return (await response.text().toDart.timeout(const Duration(seconds: 8)))
      .toDart;
}
