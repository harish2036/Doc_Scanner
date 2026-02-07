import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';

class LlmService {
  // Gemini API key - Replace with your actual API key
  static const String geminiApiKey = 'AIzaSyA5PXCVKT7-R87lgzP4_cCnq1OwmzeQ1j4';

  // Change this to your actual Dev Tunnel URL when running Ollama
  // Format: http://your-tunnel-name:port or http://localhost:XXXX
  static const String devTunnelUrl = 'https://1hl9rpqb-11434.inc1.devtunnels.ms'; // Default Ollama port

  // Summary API endpoint - Ollama uses /api/generate
  static const String summarizeEndpoint = '/api/generate';

  // Embeddings API endpoint
  static const String embeddingsEndpoint = '/v1/embeddings';

  Future<String> summarizeDocument(String text, String fileName) async {
    if (text.trim().isEmpty || text.length < 50) {
      return "This document contains images or non-summarizable components. No text content available for summarization.";
    }

    try {
      print('LLM: Summarizing document using Ollama primary...');
      final url = Uri.parse('$devTunnelUrl$summarizeEndpoint');

      final prompt = '''
You are a document summarization AI. Please analyze the following document content and provide a concise but comprehensive summary of the main points.

Document: $fileName
Content:
$text

Please provide:
1. A brief overview of the document's main topic/content
2. Key points or main arguments presented
3. Any important conclusions or recommendations

Keep the summary focused and under 300 words.
''';

      print('LLM: Sending request to Ollama...');
      final ollamaResponse = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama3:latest',
          'prompt': prompt,
          'stream': false,
          'options': {
            'temperature': 0.7,
            'top_p': 0.9,
            'num_predict': 300,
          }
        }),
      ).timeout(const Duration(seconds: 5));

      print('LLM: Ollama response status: ${ollamaResponse.statusCode}');

      if (ollamaResponse.statusCode == 200) {
        final data = jsonDecode(ollamaResponse.body);
        final summary = data['response']?.trim();
        if (summary != null && summary.isNotEmpty) {
          print('LLM: Ollama summary generated successfully (${summary.length} chars)');
          return summary;
        } else {
          throw Exception('Ollama returned empty summary payload');
        }
      } else {
        throw Exception('Ollama failed: Status ${ollamaResponse.statusCode}, ${ollamaResponse.body}');
      }
    } catch (e) {
      print('LLM: Ollama failed - $e');
      print('LLM: Falling back to Gemini...');
      try {
        print('LLM: Summarizing document using Gemini API');

        final geminiPrompt = '''
You are a document summarization AI. Please analyze the following document content and provide a concise but comprehensive summary of the main points.

Document: $fileName
Content:
$text

Please provide:
1. A brief overview of the document's main topic/content
2. Key points or main arguments presented
3. Any important conclusions or recommendations

Keep the summary focused and under 300 words.
''';

        print('LLM: Sending request to Gemini...');
        print('LLM: Using API Key: ${geminiApiKey.substring(0, 10)}...');
        final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: geminiApiKey);
        final response = await model
            .generateContent([Content.text(geminiPrompt)])
            .timeout(const Duration(seconds: 30));

        print('LLM: Gemini raw response received: ${response.text?.length ?? 0} chars');

        if (response.text != null) {
          final summary = response.text!.trim();
          print('LLM: Gemini summary generated successfully (${summary.length} chars)');
          return summary;
        } else {
          throw Exception('Gemini returned empty response');
        }
      } catch (e2) {
        print('LLM: Both Ollama and Gemini failed - $e2');
        print('LLM: Using local fallback summary');
        return _createFallbackSummary(text, fileName);
      }
    }
  }

  Future<List<String>> extractKeyPoints(String text, String fileName) async {
    if (text.trim().isEmpty) {
      return ["No content available to extract key points."];
    }

    try {
      print('LLM: Extracting key points using Ollama primary...');
      final url = Uri.parse('$devTunnelUrl$summarizeEndpoint');

      final prompt = '''
Analyze the following document content and extract the most important key points or bullet points.

Document: $fileName
Content:
$text

Please extract 3-8 most important points from this document. Format each point as a clear, concise bullet point.

Focus on:
- Main arguments or claims
- Critical information
- Key findings or conclusions
- Important numbers/data if present
- Essential recommendations

Return only the bullet points, no introduction text.
''';

      print('LLM: Sending key points request to Ollama...');
      final ollamaResponse = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama3:latest',
          'prompt': prompt,
          'stream': false,
          'options': {
            'temperature': 0.3,
            'num_predict': 500,
          }
        }),
      ).timeout(const Duration(seconds: 30));

      print('LLM: Ollama key points response status: ${ollamaResponse.statusCode}');

      if (ollamaResponse.statusCode == 200) {
        final data = jsonDecode(ollamaResponse.body);
        String responseText = data['response']?.trim() ?? '';
        print('LLM: Ollama key points extracted successfully (${responseText.length} chars)');
        return _parseKeyPointsFromResponse(responseText);
      } else {
        throw Exception('Ollama failed for key points: Status ${ollamaResponse.statusCode}, ${ollamaResponse.body}');
      }
    } catch (e) {
      print('LLM: Ollama failed for key points - $e');
      print('LLM: Falling back to Gemini for key points...');
      try {
        print('LLM: Extracting key points using Gemini API');

        final geminiPrompt = '''
Analyze the following document content and extract the most important key points or bullet points.

Document: $fileName
Content:
$text

Please extract 3-8 most important points from this document. Format each point as a clear, concise bullet point.

Focus on:
- Main arguments or claims
- Critical information
- Key findings or conclusions
- Important numbers/data if present
- Essential recommendations

Return only the bullet points, no introduction text.
''';

        print('LLM: Sending key points request to Gemini...');
        final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: geminiApiKey);
        final response = await model.generateContent([Content.text(geminiPrompt)]);

        if (response.text != null) {
          final responseText = response.text!.trim();
          print('LLM: Gemini key points extracted successfully (${responseText.length} chars)');
          return _parseKeyPointsFromResponse(responseText);
        } else {
          throw Exception('Gemini returned empty response for key points');
        }
      } catch (e2) {
        print('LLM: Both Ollama and Gemini failed for key points - $e2');
        print('LLM: Using local fallback for key points');
        return _createFallbackKeyPoints(text);
      }
    }
  }

  Future<List<double>> generateEmbeddings(String text) async {
    if (text.trim().isEmpty) {
      return [];
    }

    try {
      final url = Uri.parse('$devTunnelUrl$embeddingsEndpoint');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'all-minilm',
          'prompt': text,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final embedding = data['embedding']?.cast<double>();
        if (embedding != null && embedding.isNotEmpty) {
          return embedding;
        }
        throw Exception('Embedding payload missing data');
      } else {
        throw Exception('Failed to generate embeddings: ${response.body}');
      }
    } catch (e) {
      print('Embeddings generation failed: $e');
      return [];
    }
  }

  Future<bool> testConnection() async {
    try {
      final url = Uri.parse('$devTunnelUrl/api/tags');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('Successfully connected to Ollama. Available models: ${data['models']?.length ?? 0}');
        return true;
      }
      return false;
    } catch (e) {
      print('Failed to connect to Ollama: $e');
      return false;
    }
  }

  Future<bool> testGeminiConnection() async {
    try {
      print('Testing Gemini API connection...');
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: geminiApiKey);
      final response = await model.generateContent([
        Content.text('Say "Hello, Gemini is working!" in exactly those words.')
      ]);

      if (response.text != null && response.text!.contains('Hello, Gemini is working!')) {
        print('✅ Gemini API is working correctly');
        return true;
      } else {
        print('❌ Gemini API responded but with unexpected output: ${response.text}');
        return false;
      }
    } catch (e) {
      print('❌ Gemini API failed: $e');
      return false;
    }
  }

  List<String> _parseKeyPointsFromResponse(String response) {
    List<String> points = [];
    List<String> lines = response.split('\n').where((line) => line.trim().isNotEmpty).toList();

    for (String line in lines) {
      String cleanedLine = line.trim();
      if (cleanedLine.isEmpty) continue;

      if (cleanedLine.startsWith('•')) {
        cleanedLine = cleanedLine.substring(1).trim();
      } else if (cleanedLine.startsWith('-')) {
        cleanedLine = cleanedLine.substring(1).trim();
      } else if (cleanedLine.startsWith(RegExp(r'\d+[\.)]\s'))) {
        int dotIndex = cleanedLine.indexOf('.');
        if (dotIndex > 0) {
          cleanedLine = cleanedLine.substring(dotIndex + 1).trim();
        }
      }

      if (cleanedLine.isNotEmpty && cleanedLine.length > 10) {
        points.add(cleanedLine);
      }
    }

    if (points.isEmpty && response.trim().isNotEmpty) {
      points.add(response.trim());
    }

    return points.take(8).toList();
  }

  String _createFallbackSummary(String text, String fileName) {
    if (text.trim().isEmpty || text.length < 50) {
      return "This document contains images or non-summarizable components. No text content available for summarization.";
    }

    List<String> sentences = text.split(RegExp(r'[.!?]+')).where((s) => s.trim().length > 20).toList();

    if (sentences.isEmpty) {
      return "This document contains images or non-summarizable components. Limited text content detected.";
    }

    List<String> selectedSentences = sentences
        .where((sentence) => sentence.trim().length > 30)
        .take(3)
        .toList();

    String summary = selectedSentences.join('. ').trim();
    String fallbackPrefix =
        "⚠️ AI Summary Unavailable\n\nSince the AI services (Ollama + Gemini) are not accessible, here is a basic content preview of $fileName:\n\n";

    if (summary.length > 400) {
      summary = '${summary.substring(0, 400)}...';
    }

    return summary.isNotEmpty
        ? fallbackPrefix + summary
        : "This document contains images or non-summarizable components.";
  }

  List<String> _createFallbackKeyPoints(String text) {
    List<String> sentences = text.split(RegExp(r'[.!?]+')).where((s) => s.trim().length > 30).toList();

    return sentences
        .where((sentence) => sentence.contains(RegExp(r'(important|key|main|essential|key:|important:)', caseSensitive: false)))
        .take(5)
        .map((s) => s.trim())
        .toList();
  }

  static void setDevTunnelUrl(String url) {
    print('Dev Tunnel URL updated to: $url');
  }
}
