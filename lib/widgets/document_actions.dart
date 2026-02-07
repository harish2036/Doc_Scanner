import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_file/open_file.dart';
import '../database/database.dart';
import '../providers/app_providers.dart';
import '../screens/document_detail_screen.dart';

class DocumentActions {
  static String formatFileSize(int bytes) {
    if (bytes == 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  static void handleMenuAction(BuildContext context, WidgetRef ref, String action, Document doc) async {
    switch (action) {
      case 'summary':
        final summary = await ref.read(searchProvider.notifier).summarizeDocument(doc.filePath, doc.contentText);
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Summary - ${doc.name}'),
            content: SingleChildScrollView(child: Text(summary)),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
          ),
        );
        break;
      case 'open':
        final result = await OpenFile.open(doc.filePath);
        if (result.type != ResultType.done) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Cannot open: ${result.message}')));
        }
        break;
      case 'delete':
        await ref.read(searchProvider.notifier).deleteDocument(doc.id);
        ref.invalidate(documentsProvider);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Deleted ${doc.name}')));
        break;
    }
  }

  static void scanDocuments(BuildContext context, WidgetRef ref) async {
    final scanner = ref.read(scannerServiceProvider);
    showDialog(context: context, barrierDismissible: false, builder: (context) => const AlertDialog(content: Row(children: [CircularProgressIndicator(), SizedBox(width: 16), Text('Scanning...')])));
    
    try {
      final paths = await scanner.scanDocuments();
      Navigator.pop(context);
      
      if (paths.isEmpty) {
        showDialog(context: context, builder: (context) => AlertDialog(title: const Text('No Documents Found'), content: const Text('Check permissions and file types.'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))]));
        return;
      }
      
      await scanner.indexDocuments(paths);
      ref.invalidate(documentsProvider);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Found ${paths.length} documents')));
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  static void showClearDatabaseDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Database'),
        content: const Text('Delete ALL documents? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(appDatabaseProvider).delete(ref.read(appDatabaseProvider).documents).go();
              ref.invalidate(documentsProvider);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Database cleared')));
            },
            child: const Text('Clear All', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
