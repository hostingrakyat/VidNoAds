import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:video_compress/video_compress.dart';

enum CompressType { video, image, pdf }

enum CompressLevel { low, medium, high }

class CompressResult {
  final String outputPath;
  final int originalSize;
  final int compressedSize;
  const CompressResult(
    this.outputPath,
    this.originalSize,
    this.compressedSize,
  );
}

class Compressor {
  static Future<CompressResult> run({
    required CompressType type,
    required String inputPath,
    required CompressLevel level,
    void Function(double progress)? onProgress,
  }) {
    final originalSize = File(inputPath).lengthSync();
    return switch (type) {
      CompressType.video => _video(inputPath, level, originalSize, onProgress),
      CompressType.image => _image(inputPath, level, originalSize),
      CompressType.pdf => _pdf(inputPath, level, originalSize),
    };
  }

  static Future<CompressResult> _video(
    String path,
    CompressLevel level,
    int originalSize,
    void Function(double)? onProgress,
  ) async {
    final sub = VideoCompress.compressProgress$.subscribe(
      (p) => onProgress?.call(p / 100),
    );
    try {
      final info = await VideoCompress.compressVideo(
        path,
        quality: switch (level) {
          CompressLevel.low => VideoQuality.LowQuality,
          CompressLevel.medium => VideoQuality.MediumQuality,
          CompressLevel.high => VideoQuality.HighestQuality,
        },
        deleteOrigin: false,
        includeAudio: true,
      );
      final out = info?.path;
      if (out == null) throw Exception('Video compression failed.');
      final size = info?.filesize ?? File(out).lengthSync();
      return CompressResult(out, originalSize, size);
    } finally {
      sub.unsubscribe();
    }
  }

  static Future<CompressResult> _image(
    String path,
    CompressLevel level,
    int originalSize,
  ) async {
    final quality = switch (level) {
      CompressLevel.low => 30,
      CompressLevel.medium => 55,
      CompressLevel.high => 78,
    };
    final dir = await getTemporaryDirectory();
    final target =
        '${dir.path}/cna_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final result = await FlutterImageCompress.compressAndGetFile(
      path,
      target,
      quality: quality,
      format: CompressFormat.jpeg,
    );
    if (result == null) throw Exception('Image compression failed.');
    return CompressResult(
      result.path,
      originalSize,
      File(result.path).lengthSync(),
    );
  }

  static Future<CompressResult> _pdf(
    String path,
    CompressLevel level,
    int originalSize,
  ) async {
    final (dpi, jpegQuality) = switch (level) {
      CompressLevel.low => (90.0, 40),
      CompressLevel.medium => (120.0, 55),
      CompressLevel.high => (150.0, 72),
    };

    final bytes = await File(path).readAsBytes();
    final doc = pw.Document();

    await for (final page in Printing.raster(bytes, dpi: dpi)) {
      final png = await page.toPng();
      final jpg = await FlutterImageCompress.compressWithList(
        png,
        quality: jpegQuality,
        format: CompressFormat.jpeg,
      );
      final image = pw.MemoryImage(Uint8List.fromList(jpg));
      final wPt = page.width / dpi * 72.0;
      final hPt = page.height / dpi * 72.0;
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(wPt, hPt, marginAll: 0),
          build: (_) => pw.Image(image, fit: pw.BoxFit.fill),
        ),
      );
    }

    final outBytes = await doc.save();
    final dir = await getTemporaryDirectory();
    final target =
        '${dir.path}/cna_${DateTime.now().millisecondsSinceEpoch}.pdf';
    await File(target).writeAsBytes(outBytes);
    return CompressResult(target, originalSize, outBytes.length);
  }
}
