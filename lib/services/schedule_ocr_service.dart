import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../utils/schedule_text_parser.dart';

/// Runs on-device text recognition (Google ML Kit) on a schedule photo.
class ScheduleOcrService {
  const ScheduleOcrService();

  /// ML Kit text recognition is only available on Android and iOS.
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Returns the recognized text regrouped into visual rows.
  Future<List<String>> recognizeRows(String imagePath) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(
        InputImage.fromFilePath(imagePath),
      );
      final lines = [
        for (final block in result.blocks)
          for (final line in block.lines) OcrLine(line.text, line.boundingBox),
      ];
      return groupLinesIntoRows(lines);
    } finally {
      await recognizer.close();
    }
  }
}
