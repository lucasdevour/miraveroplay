import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

String? createWebAudioBlobUrl(Uint8List bytes, {String? fileName}) {
  final mime = _detectMimeType(fileName);
  final blobParts = <JSAny>[bytes.toJS].toJS;
  final blob = web.Blob(blobParts, web.BlobPropertyBag(type: mime));
  return web.URL.createObjectURL(blob);
}

void revokeWebAudioBlobUrl(String? url) {
  if (url != null && url.startsWith('blob:')) {
    web.URL.revokeObjectURL(url);
  }
}

String _detectMimeType(String? fileName) {
  final lower = (fileName ?? '').toLowerCase();
  if (lower.endsWith('.m4a') || lower.endsWith('.mp4')) return 'audio/mp4';
  if (lower.endsWith('.wav')) return 'audio/wav';
  if (lower.endsWith('.ogg')) return 'audio/ogg';
  if (lower.endsWith('.flac')) return 'audio/flac';
  if (lower.endsWith('.aac')) return 'audio/aac';
  return 'audio/mpeg';
}
