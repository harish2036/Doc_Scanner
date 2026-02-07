import 'dart:io' as io;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import '../database/database.dart';
import '../services/scanner_service.dart';
import '../services/llm_service.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase();
});

final scannerServiceProvider = Provider<DocumentScannerService>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return DocumentScannerService(database);
});

final llmServiceProvider = Provider<LlmService>((ref) {
  return LlmService();
});

// Provider for all documents
final documentsProvider = StreamProvider<List<Document>>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return database.watchDocuments();
});

extension on AppDatabase {
  Stream<List<Document>> watchDocuments() {
    return select(documents).watch();
  }
}

// Provider for searched documents
final searchProvider = StateNotifierProvider<SearchNotifier, SearchState>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return SearchNotifier(database);
});

class SearchState {
  final List<Document> documents;
  final bool isLoading;
  final String? error;

  SearchState({
    this.documents = const [],
    this.isLoading = false,
    this.error,
  });

  SearchState copyWith({
    List<Document>? documents,
    bool? isLoading,
    String? error,
  }) {
    return SearchState(
      documents: documents ?? this.documents,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

class SearchNotifier extends StateNotifier<SearchState> {
  SearchNotifier(this.database) : super(SearchState()) {
    loadAllDocuments();
  }

  final AppDatabase database;

  Future<void> loadAllDocuments() async {
    try {
      state = state.copyWith(isLoading: true);
      final docs = await database.getAllDocuments();
      state = state.copyWith(documents: docs, isLoading: false);
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> searchDocuments(String query) async {
    try {
      state = state.copyWith(isLoading: true);

      if (query.isEmpty) {
        final docs = await database.getAllDocuments();
        state = state.copyWith(documents: docs, isLoading: false);
      } else {
        // Enhanced search: search in name, content, and summary
        final allDocs = await database.getAllDocuments();
        final filteredDocs = allDocs.where((doc) {
          return doc.name.toLowerCase().contains(query.toLowerCase()) ||
                 (doc.contentText?.toLowerCase() ?? '').contains(query.toLowerCase()) ||
                 (doc.summary?.toLowerCase() ?? '').contains(query.toLowerCase()) ||
                 (doc.keyPoints?.toLowerCase() ?? '').contains(query.toLowerCase());
        }).toList();
        state = state.copyWith(documents: filteredDocs, isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<String> summarizeDocument(String filePath, String? content) async {
    if (content == null || content.isEmpty) {
      return "No content available to summarize.";
    }

    // Use LLM service for summarization
    final llmService = LlmService();
    String fileName = filePath.split('/').last;
    return await llmService.summarizeDocument(content, fileName);
  }

  // Generate key points from content
  Future<List<String>> generateKeyPoints(String filePath, String? content) async {
    if (content == null || content.isEmpty) {
      return ["No content available for key points."];
    }

    // Use LLM service for key points extraction
    final llmService = LlmService();
    String fileName = filePath.split('/').last;
    return await llmService.extractKeyPoints(content, fileName);
  }

  // Open document using system file opener
  Future<bool> openDocumentInSystem(String filePath) async {
    try {
      // Check if file exists
      final file = io.File(filePath);
      if (!file.existsSync()) {
        return false;
      }

      // For Android, we cannot directly open files in native apps without special permissions
      // We'll return false to fall back to the in-app viewer
      return false; // This will trigger the fallback to DocumentDetailScreen

      // Note: In a production app, you would use:
      // - Platform channels to call Android's ACTION_VIEW intent
      // - File picker + launch packages
      // - Or a specialized PDF viewer package

    } catch (e) {
      print('Error opening document: $e');
      return false;
    }
  }

  // Update document summary in database
  Future<void> updateDocumentSummary(int documentId, String summary) async {
    try {
      await database.updateDocument(
        DocumentsCompanion(
          id: drift.Value(documentId),
          summary: drift.Value(summary),
        ),
      );
    } catch (e) {
      print('Error updating summary: $e');
      rethrow;
    }
  }

  // Update document key points in database
  Future<void> updateDocumentKeyPoints(int documentId, List<String> keyPoints) async {
    try {
      await database.updateDocument(
        DocumentsCompanion(
          id: drift.Value(documentId),
          keyPoints: drift.Value(keyPoints.join('\n')),
        ),
      );
    } catch (e) {
      print('Error updating key points: $e');
      rethrow;
    }
  }

  // Delete document from database
  Future<void> deleteDocument(int documentId) async {
    try {
      await database.deleteDocument(documentId);
      print('Document deleted successfully: $documentId');
    } catch (e) {
      print('Error deleting document: $e');
      rethrow;
    }
  }
}
