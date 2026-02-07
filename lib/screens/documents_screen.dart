import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/database.dart';
import '../providers/app_providers.dart';
import 'document_detail_screen.dart';
import '../widgets/document_actions.dart';

class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchState = ref.watch(searchProvider);
    final searchNotifier = ref.read(searchProvider.notifier);
    final documentsAsync = ref.watch(documentsProvider);
    final searchController = TextEditingController();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Scanner'),
        actions: [
          IconButton(
            icon: Icon(searchState.sortAscending ? Icons.sort_by_alpha : Icons.sort_by_alpha_outlined),
            onPressed: () => searchNotifier.toggleSort(),
            tooltip: searchState.sortAscending ? 'Sort Z-A' : 'Sort A-Z',
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: () => searchNotifier.loadAllDocuments()),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear_db') DocumentActions.showClearDatabaseDialog(context, ref);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'clear_db', child: Row(children: [Icon(Icons.delete_sweep, color: Colors.red), SizedBox(width: 8), Text('Clear Database')])),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Search documents...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => searchNotifier.searchDocuments(searchController.text),
                ),
              ),
              onSubmitted: (query) => searchNotifier.searchDocuments(query),
              onChanged: (query) { if (query.isEmpty) searchNotifier.loadAllDocuments(); },
            ),
          ),
          Expanded(
            child: documentsAsync.when(
              data: (docs) {
                final displayDocs = searchState.isLoading ? [] : (searchState.documents.isEmpty && searchState.error == null ? docs : searchState.documents);
                return searchState.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : displayDocs.isEmpty
                    ? const Center(child: Text('No documents found'))
                    : ListView.separated(
                        itemCount: displayDocs.length,
                        separatorBuilder: (context, index) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final doc = displayDocs[index];
                          return ListTile(
                            title: Text(doc.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                            subtitle: Text('Size: ${DocumentActions.formatFileSize(doc.size)}'),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) => DocumentActions.handleMenuAction(context, ref, value, doc),
                              itemBuilder: (context) => [
                                const PopupMenuItem(value: 'summary', child: ListTile(leading: Icon(Icons.summarize), title: Text('Summary'), contentPadding: EdgeInsets.zero)),
                                const PopupMenuItem(value: 'open', child: ListTile(leading: Icon(Icons.open_in_new), title: Text('Open'), contentPadding: EdgeInsets.zero)),
                                const PopupMenuDivider(),
                                const PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete, color: Colors.red), title: Text('Delete', style: TextStyle(color: Colors.red)), contentPadding: EdgeInsets.zero)),
                              ],
                            ),
                          );
                        },
                      );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => DocumentActions.scanDocuments(context, ref),
        child: const Icon(Icons.search),
      ),
    );
  }
}
