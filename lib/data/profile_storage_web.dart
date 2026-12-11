import 'dart:js_interop';

@JS('window.localStorage')
external _LocalStorage get _storage;

extension type _LocalStorage(JSObject _) implements JSObject {
  external JSString? getItem(JSString key);
  external void setItem(JSString key, JSString value);
}

const _key = 'plantpedia.profiles.v1';
String? readBrowserProfile() => _storage.getItem(_key.toJS)?.toDart;
void writeBrowserProfile(String value) =>
    _storage.setItem(_key.toJS, value.toJS);
