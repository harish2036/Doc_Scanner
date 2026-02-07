import 'dart:io' as io;
import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

class PptxExtractor {
  static Future<String> extractText(String filePath) async {
    try {
      print('PPTX: Starting extraction for: $filePath');
      List<int> bytes = await io.File(filePath).readAsBytes();
      Archive archive = ZipDecoder().decodeBytes(bytes);
      
      StringBuffer extractedText = StringBuffer();
      int slideCount = 0;
      
      List<ArchiveFile> slideFiles = [];
      for (var file in archive) {
        if (file.name.startsWith('ppt/slides/slide') && file.name.endsWith('.xml')) {
          slideFiles.add(file);
        }
      }
      
      slideFiles.sort((a, b) {
        int numA = int.tryParse(a.name.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        int numB = int.tryParse(b.name.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        return numA.compareTo(numB);
      });
      
      for (var slideFile in slideFiles) {
        slideCount++;
        String xmlContent = utf8.decode(slideFile.content as List<int>);
        XmlDocument document = XmlDocument.parse(xmlContent);
        var textNodes = document.findAllElements('a:t');
        
        StringBuffer slideText = StringBuffer();
        for (var node in textNodes) {
          String text = node.innerText.trim();
          if (text.isNotEmpty) {
            slideText.write(text);
            slideText.write(' ');
          }
        }
        
        String slideContent = slideText.toString().trim();
        if (slideContent.isNotEmpty) {
          if (extractedText.isNotEmpty) extractedText.write('\n\n--- Slide $slideCount ---\n\n');
          else extractedText.write('--- Slide $slideCount ---\n\n');
          extractedText.write(slideContent);
        }
      }
      
      String finalText = extractedText.toString().trim();
      
      if (finalText.isEmpty) return _createEmptyMessage(filePath, slideCount);
      
      String baseName = p.basenameWithoutExtension(filePath);
      int fileSize = await io.File(filePath).length();
      String header = '''PowerPoint: $baseName.pptx
File: $filePath
Size: ${fileSize} bytes
Slides: $slideCount
Extraction: Successful

--- Presentation Content ---

''';
      
      print('PPTX: Extracted ${finalText.length} characters from $slideCount slides');
      return header + finalText;
      
    } catch (e) {
      print('PPTX: Error: $e');
      return _createErrorMessage(filePath, e);
    }
  }

  static String _createEmptyMessage(String filePath, int slideCount) {
    String baseName = p.basenameWithoutExtension(filePath);
    return '''PowerPoint: $baseName.pptx
File: $filePath
Slides: $slideCount

Status: No text found.

This presentation may contain only images.

The document has been indexed.''';
  }

  static String _createErrorMessage(String filePath, dynamic error) {
    String baseName = p.basename(filePath);
    return '''PowerPoint: $baseName
Text extraction failed.

Error: $error

The document has been indexed.''';
  }
}
