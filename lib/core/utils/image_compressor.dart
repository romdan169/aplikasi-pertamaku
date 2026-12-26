import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class CompressedImageResult {
  const CompressedImageResult({
    required this.bytes,
    required this.ext,
    required this.contentType,
    required this.originalBytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final String ext;
  final String contentType;
  final int originalBytes;
  final int width;
  final int height;

  int get compressedBytes => bytes.length;

  int get savedPercent {
    if (originalBytes <= 0 || compressedBytes >= originalBytes) return 0;
    return (((originalBytes - compressedBytes) / originalBytes) * 100).round();
  }

  String get summaryLabel {
    final finalSize = ImageCompressor.formatBytes(compressedBytes);
    final extUpper = ext.toUpperCase();
    if (savedPercent >= 5) {
      final origSize = ImageCompressor.formatBytes(originalBytes);
      return '$finalSize • $extUpper (dari $origSize, hemat $savedPercent%)';
    }
    return '$finalSize • $extUpper';
  }
}

class ImageCompressPreset {
  const ImageCompressPreset({
    required this.pickerMaxDimension,
    required this.pickerQuality,
    required this.maxDimension,
    required this.minDimension,
    required this.targetMaxBytes,
    required this.hardMaxBytes,
    required this.initialQuality,
    required this.minQuality,
    this.allowedExts = const ['jpg', 'jpeg', 'png', 'webp'],
  });

  final double pickerMaxDimension;
  final int pickerQuality;
  final int maxDimension;
  final int minDimension;
  final int targetMaxBytes;
  final int hardMaxBytes;
  final int initialQuality;
  final int minQuality;
  final List<String> allowedExts;

  static const avatar = ImageCompressPreset(
    pickerMaxDimension: 900,
    pickerQuality: 85,
    maxDimension: 600,
    minDimension: 400,
    targetMaxBytes: 120 * 1024,
    hardMaxBytes: 512 * 1024,
    initialQuality: 78,
    minQuality: 45,
  );

  static const buktiBayar = ImageCompressPreset(
    pickerMaxDimension: 1600,
    pickerQuality: 88,
    maxDimension: 1280,
    minDimension: 900,
    targetMaxBytes: 220 * 1024,
    hardMaxBytes: 1024 * 1024,
    initialQuality: 78,
    minQuality: 45,
  );

  static const lampiranSurat = ImageCompressPreset(
    pickerMaxDimension: 1600,
    pickerQuality: 88,
    maxDimension: 1280,
    minDimension: 900,
    targetMaxBytes: 250 * 1024,
    hardMaxBytes: 2 * 1024 * 1024,
    initialQuality: 78,
    minQuality: 45,
  );

  static const hasilSurat = ImageCompressPreset(
    pickerMaxDimension: 1800,
    pickerQuality: 90,
    maxDimension: 1400,
    minDimension: 1000,
    targetMaxBytes: 320 * 1024,
    hardMaxBytes: 2 * 1024 * 1024,
    initialQuality: 80,
    minQuality: 50,
    allowedExts: ['jpg', 'jpeg', 'png'],
  );
}

class ImageCompressor {
  ImageCompressor._();

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.round()} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }

  static Future<CompressedImageResult> compress({
    required Uint8List bytes,
    required String fileName,
    required ImageCompressPreset preset,
  }) {
    final args = _CompressArgs(
      bytes: bytes,
      fileName: fileName,
      maxDimension: preset.maxDimension,
      minDimension: preset.minDimension,
      targetMaxBytes: preset.targetMaxBytes,
      hardMaxBytes: preset.hardMaxBytes,
      initialQuality: preset.initialQuality,
      minQuality: preset.minQuality,
      allowedExts: preset.allowedExts,
    );
    return compute(_compressInIsolate, args);
  }
}

class _CompressArgs {
  const _CompressArgs({
    required this.bytes,
    required this.fileName,
    required this.maxDimension,
    required this.minDimension,
    required this.targetMaxBytes,
    required this.hardMaxBytes,
    required this.initialQuality,
    required this.minQuality,
    required this.allowedExts,
  });

  final Uint8List bytes;
  final String fileName;
  final int maxDimension;
  final int minDimension;
  final int targetMaxBytes;
  final int hardMaxBytes;
  final int initialQuality;
  final int minQuality;
  final List<String> allowedExts;
}

(String, String) _detectFormat(Uint8List bytes, String fileName) {
  if (bytes.length >= 4 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return ('png', 'image/png');
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return ('jpg', 'image/jpeg');
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return ('webp', 'image/webp');
  }
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.png')) return ('png', 'image/png');
  if (lower.endsWith('.webp')) return ('webp', 'image/webp');
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
    return ('jpg', 'image/jpeg');
  }
  return ('unknown', 'application/octet-stream');
}

img.Image _resizeMax(img.Image src, int maxDim) {
  final longest = src.width > src.height ? src.width : src.height;
  if (longest <= maxDim) return src;
  if (src.width >= src.height) {
    return img.copyResize(
      src,
      width: maxDim,
      interpolation: img.Interpolation.average,
    );
  }
  return img.copyResize(
    src,
    height: maxDim,
    interpolation: img.Interpolation.average,
  );
}

img.Image _flattenToWhite(img.Image src) {
  if (!src.hasAlpha && src.palette == null && src.numChannels == 3) {
    return src;
  }
  final bg = img.Image(width: src.width, height: src.height, numChannels: 3);
  img.fill(bg, color: img.ColorRgb8(255, 255, 255));
  img.compositeImage(bg, src);
  return bg;
}

CompressedImageResult _compressInIsolate(_CompressArgs args) {
  final (origExt, origMime) = _detectFormat(args.bytes, args.fileName);
  final origAllowed = args.allowedExts.contains(origExt);

  final decoded = img.decodeImage(args.bytes);
  if (decoded == null) {
    if (!origAllowed) {
      throw const FormatException(
        'Format file tidak didukung. Gunakan gambar JPG atau PNG.',
      );
    }
    if (args.bytes.length > args.hardMaxBytes) {
      throw FormatException(
        'Ukuran gambar melebihi batas maksimal ${ImageCompressor.formatBytes(args.hardMaxBytes)}.',
      );
    }
    return CompressedImageResult(
      bytes: args.bytes,
      ext: origExt,
      contentType: origMime,
      originalBytes: args.bytes.length,
      width: 0,
      height: 0,
    );
  }

  final oriented = img.bakeOrientation(decoded);
  final origLongest =
      oriented.width > oriented.height ? oriented.width : oriented.height;

  if (origLongest <= args.maxDimension &&
      args.bytes.length <= args.targetMaxBytes &&
      origAllowed) {
    return CompressedImageResult(
      bytes: args.bytes,
      ext: origExt,
      contentType: origMime,
      originalBytes: args.bytes.length,
      width: oriented.width,
      height: oriented.height,
    );
  }

  var current = _resizeMax(oriented, args.maxDimension);
  var flattened = _flattenToWhite(current);
  var quality = args.initialQuality;
  var bestBytes = Uint8List.fromList(img.encodeJpg(flattened, quality: quality));
  var bestWidth = flattened.width;
  var bestHeight = flattened.height;

  while (bestBytes.length > args.targetMaxBytes && quality > args.minQuality) {
    quality = (quality - 8).clamp(args.minQuality, args.initialQuality);
    final candidate =
        Uint8List.fromList(img.encodeJpg(flattened, quality: quality));
    if (candidate.length < bestBytes.length) {
      bestBytes = candidate;
    }
  }

  var curMax = args.maxDimension;
  while (bestBytes.length > args.targetMaxBytes && curMax > args.minDimension) {
    final nextMax = (curMax * 0.82).round().clamp(args.minDimension, curMax);
    if (nextMax >= curMax) break;
    curMax = nextMax;
    current = _resizeMax(oriented, curMax);
    flattened = _flattenToWhite(current);
    final candidate =
        Uint8List.fromList(img.encodeJpg(flattened, quality: args.minQuality));
    if (candidate.length < bestBytes.length) {
      bestBytes = candidate;
      bestWidth = flattened.width;
      bestHeight = flattened.height;
    }
  }

  if (origLongest <= args.maxDimension &&
      origAllowed &&
      args.bytes.length <= bestBytes.length &&
      args.bytes.length <= args.hardMaxBytes) {
    return CompressedImageResult(
      bytes: args.bytes,
      ext: origExt,
      contentType: origMime,
      originalBytes: args.bytes.length,
      width: oriented.width,
      height: oriented.height,
    );
  }

  if (bestBytes.length > args.hardMaxBytes) {
    throw FormatException(
      'Ukuran gambar (${ImageCompressor.formatBytes(bestBytes.length)}) '
      'masih melebihi batas maksimal ${ImageCompressor.formatBytes(args.hardMaxBytes)}. '
      'Coba pilih foto lain dengan resolusi lebih kecil.',
    );
  }

  return CompressedImageResult(
    bytes: bestBytes,
    ext: 'jpg',
    contentType: 'image/jpeg',
    originalBytes: args.bytes.length,
    width: bestWidth,
    height: bestHeight,
  );
}
