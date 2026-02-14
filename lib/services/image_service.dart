import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart' as path_provider;
import 'package:path/path.dart' as p;

class ImageService {
  static Future<File?> compressImage(File file) async {
    const int maxSizeBytes = 600 * 600; // 1 MB sınırı
    
    if (await file.length() <= maxSizeBytes) return file;

    final tempDir = await path_provider.getTemporaryDirectory();
    final targetPath = p.join(tempDir.path, "${DateTime.now().millisecondsSinceEpoch}.jpg");

    // Sıkıştırma işlemi
    var result = await FlutterImageCompress.compressAndGetFile(
      file.absolute.path,
      targetPath,
      quality: 70, // Kaliteyi %70'e çekmek genellikle 1MB altına düşürür
      minWidth: 600,
      minHeight: 600,
    );

    return result != null ? File(result.path) : null;
  }
}