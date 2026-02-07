import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database.dart';
import '../providers/app_providers.dart';

class DocumentDetailScreen extends ConsumerWidget {
  const DocumentDetailScreen({super.key, required this.document});
  final Document document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(document.name)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildInfoCard(),
            const SizedBox(height: 16),
            _buildSummarySection(),
            const SizedBox(height: 16),
            if (document.contentText != null && document.contentText!.isNotEmpty) _buildContentSection(context),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    String ext = document.name.split('.').last.toUpperCase();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Document Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Chip(label: Text(ext), backgroundColor: _getFileTypeColor(ext), labelStyle: const TextStyle(color: Colors.white)),
            const SizedBox(height: 8),
            Text('Size: ${_formatFileSize(document.size)}'),
            Text('Modified: ${document.modifiedDate.toLocal().toString().split('.')[0]}'),
          ],
        ),
      ),
    );
  }

  Widget _buildSummarySection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(document.summary ?? 'No summary available'),
          ],
        ),
      ),
    );
  }

  Widget _buildContentSection(BuildContext context) {
    final previewText = document.contentText!.length > 500 ? '${document.contentText!.substring(0, 500)}...' : document.contentText!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Content Preview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(previewText, style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }

  Color _getFileTypeColor(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf': return Colors.red;
      case 'docx': case 'doc': return Colors.blue;
      case 'txt': return Colors.green;
      case 'ppt': case 'pptx': return Colors.orange;
      default: return Colors.grey;
    }
  }

  String _formatFileSize(int bytes) {
    const sizes = ['B', 'KB', 'MB', 'GB'];
    if (bytes == 0) return '0 B';
    final i = (bytes.toStringAsFixed(0).length / 3).floor();
    return '${(bytes / (1024 ^ i)).toStringAsFixed(1)} ${sizes[i]}';
  }
}
