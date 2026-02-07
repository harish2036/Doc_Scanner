import 'dart:io' as io;
import 'package:path/path.dart' as p;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class ImageExtractor {
  static Future<String> extractText(String filePath) async {
    final textRecognizer = TextRecognizer();
    try {
      print('OCR: Starting extraction for: $filePath');
      
      final inputImage = InputImage.fromFilePath(filePath);
      final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
      
      String extractedText = recognizedText.text;
      
      if (extractedText.trim().isEmpty) return _createEmptyMessage(filePath);
      
      String baseName = p.basenameWithoutExtension(filePath);
      int fileSize = await io.File(filePath).length();
      String header = '''Scanned Document: $baseName
File: $filePath
Size: ${fileSize} bytes
Extraction: OCR (Google ML Kit)

--- Extracted Text ---

''';
      
      print('OCR: Extracted ${extractedText.length} characters');
      return header + extractedText;
      
    } catch (e) {
      print('OCR: Error: $e');
      return _createErrorMessage(filePath, e);
    } finally {
      textRecognizer.close();
    }
  }

  static String _createEmptyMessage(String filePath) {
    String baseName = p.basenameWithoutExtension(filePath);
    return '''Image Document: $baseName
File: $filePath

Status: OCR completed but no text found.

This image may not contain readable text.

The document has been indexed.''';
  }

  static String _createErrorMessage(String filePath, dynamic error) {
    String baseName = p.basename(filePath);
    return '''Image Document: $baseName
OCR extraction failed.

Error: $error

The document has been indexed.''';
  }
}
