import 'dart:convert';
import 'dart:typed_data';

class ParsedId3Metadata {
  const ParsedId3Metadata({
    this.title,
    this.artist,
    this.album,
    this.artworkBytes,
  });

  final String? title;
  final String? artist;
  final String? album;
  final Uint8List? artworkBytes;
}

/// Parser leve de ID3v2.3 / ID3v2.4 em memória (funciona na Web e Mobile).
ParsedId3Metadata parseId3FromBytes(Uint8List bytes) {
  if (bytes.length < 10) return const ParsedId3Metadata();
  if (bytes[0] != 0x49 || bytes[1] != 0x44 || bytes[2] != 0x33) {
    return const ParsedId3Metadata();
  }

  final version = bytes[3];
  final tagSize = _readSynchsafeInt(bytes, 6);
  final endOffset = (10 + tagSize).clamp(10, bytes.length);

  String? title;
  String? artist;
  String? album;
  Uint8List? artwork;

  var offset = 10;
  // Pula extended header se a flag (bit 6) estiver ativa
  if ((bytes[5] & 0x40) != 0 && offset + 4 <= endOffset) {
    final extSize = version == 4
        ? _readSynchsafeInt(bytes, offset)
        : _readBigEndianInt(bytes, offset);
    offset += extSize + (version == 3 ? 4 : 0);
  }

  while (offset + 10 <= endOffset) {
    if (bytes[offset] == 0) break;

    final frameId = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final frameSize = version == 4
        ? _readSynchsafeInt(bytes, offset + 4)
        : _readBigEndianInt(bytes, offset + 4);

    if (frameSize <= 0 || offset + 10 + frameSize > endOffset) break;

    final payload = bytes.sublist(offset + 10, offset + 10 + frameSize);

    if (frameId == 'TIT2') {
      title = _decodeTextFrame(payload);
    } else if (frameId == 'TPE1') {
      artist = _decodeTextFrame(payload);
    } else if (frameId == 'TALB') {
      album = _decodeTextFrame(payload);
    } else if (frameId == 'APIC' && artwork == null) {
      artwork = _extractApicImage(payload);
    }

    offset += 10 + frameSize;
  }

  return ParsedId3Metadata(
    title: title,
    artist: artist,
    album: album,
    artworkBytes: artwork,
  );
}

int _readSynchsafeInt(Uint8List b, int o) =>
    ((b[o] & 0x7F) << 21) |
    ((b[o + 1] & 0x7F) << 14) |
    ((b[o + 2] & 0x7F) << 7) |
    (b[o + 3] & 0x7F);

int _readBigEndianInt(Uint8List b, int o) =>
    (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

String? _decodeTextFrame(Uint8List payload) {
  if (payload.length < 2) return null;
  final encoding = payload[0];
  final data = payload.sublist(1);
  try {
    String decoded;
    if (encoding == 0) {
      decoded = latin1.decode(data, allowInvalid: true);
    } else if (encoding == 3) {
      decoded = utf8.decode(data, allowMalformed: true);
    } else if (encoding == 1 || encoding == 2) {
      decoded = _decodeUtf16(data);
    } else {
      decoded = utf8.decode(data, allowMalformed: true);
    }
    final cleaned = decoded
        .replaceAll('\x00', '')
        .replaceAll('\uFEFF', '')
        .replaceAll(RegExp(r'utf-?8', caseSensitive: false), '')
        .replaceAll(RegExp(r'iso-8859-1', caseSensitive: false), '')
        .trim();
    return cleaned.isEmpty ? null : cleaned;
  } catch (_) {
    return null;
  }
}

String _decodeUtf16(Uint8List data) {
  if (data.length < 2) return '';
  var start = 0;
  var littleEndian = false;
  if (data[0] == 0xFF && data[1] == 0xFE) {
    littleEndian = true;
    start = 2;
  } else if (data[0] == 0xFE && data[1] == 0xFF) {
    littleEndian = false;
    start = 2;
  }
  final codeUnits = <int>[];
  for (var i = start; i + 1 < data.length; i += 2) {
    final unit = littleEndian
        ? (data[i] | (data[i + 1] << 8))
        : ((data[i] << 8) | data[i + 1]);
    if (unit != 0) codeUnits.add(unit);
  }
  return String.fromCharCodes(codeUnits);
}

Uint8List? _extractApicImage(Uint8List payload) {
  if (payload.length < 6) return null;
  final encoding = payload[0];
  var i = 1;
  // MIME type termina em 0x00
  while (i < payload.length && payload[i] != 0) {
    i++;
  }
  i++; // pula null do MIME
  if (i >= payload.length) return null;
  i++; // pula picture type byte

  // Description termina em 0x00 (ou 0x00 0x00 para UTF-16)
  if (encoding == 1 || encoding == 2) {
    while (i + 1 < payload.length && !(payload[i] == 0 && payload[i + 1] == 0)) {
      i += 2;
    }
    i += 2;
  } else {
    while (i < payload.length && payload[i] != 0) {
      i++;
    }
    i++;
  }

  if (i >= payload.length) return null;
  final imgBytes = payload.sublist(i);
  return imgBytes.length > 32 ? imgBytes : null;
}
