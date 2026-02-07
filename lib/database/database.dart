import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'dart:io';

part 'database.g.dart';

@DriftDatabase(tables: [Documents, Comments])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final directory = await getApplicationDocumentsDirectory();
      final path = p.join(directory.path, 'docscanner_db.sqlite');
      final file = File(path);
      return NativeDatabase(file);
    });
  }

  // DAO methods
  Future<List<Document>> getAllDocuments() async => select(documents).get();

  Future<Document?> getDocument(int id) async =>
    (select(documents)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> insertDocument(DocumentsCompanion document) async {
    final existing = await (select(documents)..where((t) => t.filePath.equals(document.filePath.value))).getSingleOrNull();
    if (existing != null) {
      // Update if file was modified
      if (document.modifiedDate.present && existing.modifiedDate != document.modifiedDate.value) {
        await (update(documents)..where((t) => t.id.equals(existing.id))).write(document);
      }
      return existing.id;
    }
    return await into(documents).insert(document);
  }

  Future<bool> updateDocument(DocumentsCompanion document) async =>
    update(documents).replace(document);

  Future<int> deleteDocument(int id) async =>
    (delete(documents)..where((t) => t.id.equals(id))).go();

  // For Comments
  Future<List<Comment>> getCommentsForDocument(int documentId) async =>
    (select(comments)..where((t) => t.documentId.equals(documentId))).get();

  Future<int> insertComment(CommentsCompanion comment) async =>
    into(comments).insert(comment);
}

@DataClassName('Document')
class Documents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get filePath => text()();
  TextColumn get name => text()();
  IntColumn get size => integer()();
  DateTimeColumn get modifiedDate => dateTime()();
  TextColumn get contentText => text().nullable()();
  TextColumn get embeddings => text().nullable()();
  TextColumn get summary => text().nullable()();
  TextColumn get keyPoints => text().nullable()();
}

@DataClassName('Comment')
class Comments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get documentId => integer().references(Documents, #id)();
  TextColumn get commentText => text()();
  DateTimeColumn get timestamp => dateTime().withDefault(currentDateAndTime)();
  TextColumn get position => text().nullable()();
}
