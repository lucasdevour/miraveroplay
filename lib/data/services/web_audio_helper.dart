import 'dart:typed_data';

import 'web_audio_helper_stub.dart'
    if (dart.library.js_interop) 'web_audio_helper_web.dart' as impl;

String? createWebAudioBlobUrl(Uint8List bytes, {String? fileName}) =>
    impl.createWebAudioBlobUrl(bytes, fileName: fileName);

void revokeWebAudioBlobUrl(String? url) => impl.revokeWebAudioBlobUrl(url);
