import 'dart:io' as io;
import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

class DocxExtractor {
  static Future<String> extractText(String filePath) async {
    try {
      print('DOCX: Starting extraction for: $filePath');
      List<int> bytes = await io.File(filePath).readAsBytes();
      Archive archive = ZipDecoder().decodeBytes(bytes);
      
      ArchiveFile? documentXml;
      for (var file in archive) {
        if (file.name == 'word/document.xml') {
          documentXml = file;
          break;
        }
      }
      
      if (documentXml == null) throw Exception('document.xml not found');
      
      String xmlContent = utf8.decode(documentXml.content as List<int>);
      XmlDocument document = XmlDocument.parse(xmlContent);
      
      StringBuffer extractedText = StringBuffer();
      var textNodes = document.findAllElements('w:t');
      
      for (var node in textNodes) {
        String text = node.innerText;
        if (text.isNotEmpty) {
          extractedText.write(text);
          extractedText.write(' ');
        }
      }
      
      String finalText = extractedText.toString().trim();
      
      if (finalText.isEmpty) return _createEmptyMessage(filePath);
      
      String baseName = p.basenameWithoutExtension(filePath);
      int fileSize = await io.File(filePath).length();
      String header = '''Word Document: $baseName.docx
File: $filePath
Size: ${fileSize} bytes
Extraction: Successful

--- Document Content ---

''';
      
      print('DOCX: Extracted ${finalText.length} characters');
      return header + finalText;
      
    } catch (e) {
      print('DOCX: Error: $e');
      return _createErrorMessage(filePath, e);
    }
  }

  static String _createEmptyMessage(String filePath) {
    String baseName = p.basenameWithoutExtension(filePath);
    return '''Word Document: $baseName.docx
File: $filePath

Status: No text found.

This document may be empty or contain only images.

The document has been indexed.''';
  }

  static String _createErrorMessage(String filePath, dynamic error) {
    String baseName = p.basename(filePath);
    return '''Word Document: $baseName
Text extraction failed.

Error: $error

The document has been indexed.''';
  }
}
