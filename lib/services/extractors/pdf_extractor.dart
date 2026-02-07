import 'dart:io' as io;
import 'package:path/path.dart' as p;
import 'package:syncfusion_flutter_pdf/pdf.dart';

class PdfExtractor {
  static Future<String> extractText(String filePath) async {
    PdfDocument? doc;
    try {
      print('PDF: Starting extraction for: $filePath');
      List<int> bytes = await io.File(filePath).readAsBytes();
      doc = PdfDocument(inputBytes: bytes);
      
      StringBuffer extractedText = StringBuffer();
      int totalChars = 0;

      for (int i = 0; i < doc.pages.count; i++) {
        try {
          String pageText = PdfTextExtractor(doc).extractText(startPageIndex: i, endPageIndex: i);
          if (pageText.trim().isNotEmpty) {
            if (extractedText.isNotEmpty) extractedText.write('\n\n--- Page ${i + 1} ---\n\n');
            else extractedText.write('--- Page ${i + 1} ---\n\n');
            extractedText.write(pageText.trim());
            totalChars += pageText.length;
          }
        } catch (e) {
          print('PDF: Error on page ${i + 1}: $e');
        }
      }

      int pageCount = doc.pages.count;
      doc?.dispose();

      if (extractedText.isNotEmpty) {
        String baseName = p.basenameWithoutExtension(filePath);
        int fileSize = await io.File(filePath).length();
        String header = '''PDF Document: $baseName.pdf
File: $filePath
Size: ${fileSize} bytes
Pages: $pageCount
Extraction: Successful

''';
        print('PDF: Extracted $totalChars characters from $pageCount pages');
        return header + extractedText.toString();
      } else {
        return _createScannedPdfMessage(filePath, pageCount);
      }
    } catch (e) {
      print('PDF: Error: $e');
      doc?.dispose();
      return _createErrorMessage(filePath, e);
    }
  }

  static String _createScannedPdfMessage(String filePath, int pageCount) {
    String baseName = p.basenameWithoutExtension(filePath);
    return '''Scanned PDF: $baseName.pdf
File: $filePath
Pages: $pageCount

Status: This is a scanned PDF without a text layer.

To extract text:
• Convert PDF pages to images
• Scan images using the app
• Or use external OCR tools

The document has been indexed.''';
  }

  static String _createErrorMessage(String filePath, dynamic error) {
    String baseName = p.basename(filePath);
    return '''PDF Document: $baseName
Text extraction failed.

Error: $error

The document has been indexed.''';
  }
}
