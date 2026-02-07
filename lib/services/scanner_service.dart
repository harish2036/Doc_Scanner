import 'dart:io' as io;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:drift/drift.dart' as drift;
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import '../database/database.dart';
import 'extractors/pdf_extractor.dart';
import 'extractors/docx_extractor.dart';
import 'extractors/pptx_extractor.dart';
import 'extractors/image_extractor.dart';

class DocumentScannerService {
  DocumentScannerService(this.database);
  final AppDatabase database;

  Future<List<String>> scanDocuments() async {
    List<String> documentPaths = [];
    final extensions = {'pdf', 'docx', 'doc', 'txt', 'pptx', 'ppt', 'xlsx', 'xls', 'odt', 'rtf'};

    if (io.Platform.isAndroid) {
      bool hasPermissions = await _requestStoragePermissions();
      if (!hasPermissions) {
        String? selectedDirectory = await _requestFolderSelection();
        if (selectedDirectory != null) {
          documentPaths = await _scanSelectedDirectory(selectedDirectory);
        } else {
          documentPaths = await _scanPublicDirectories();
        }
      } else {
        documentPaths = await _scanWithPermissions();
      }
    } else if (io.Platform.isIOS) {
      var directory = await getApplicationDocumentsDirectory();
      io.Directory docsDir = io.Directory(directory.path);
      if (docsDir.existsSync()) {
        await _scanDirectory(docsDir, documentPaths, extensions);
      }
    }

    print('Scan complete. Found: ${documentPaths.length} documents');
    print('Sample paths: ${documentPaths.take(5).join(", ")}');
    return documentPaths;
  }

  Future<void> _scanDirectory(io.Directory dir, List<String> paths, Set<String> extensions, {bool recursive = true, int depth = 0}) async {
    if (depth > 20) return; // Prevent infinite recursion
    try {
      await for (var entity in dir.list(followLinks: false)) {
        if (entity is io.Directory) {
          if (!recursive) continue;
          final dirName = p.basename(entity.path);
          if (dirName.startsWith('.')) continue;
          await _scanDirectory(entity, paths, extensions, depth: depth + 1);
        } else if (entity is io.File) {
          String ext = p.extension(entity.path).toLowerCase().replaceFirst('.', '');
          if (extensions.contains(ext) && !paths.contains(entity.path)) {
            paths.add(entity.path);
          }
        }
      }
    } catch (e) {
      // Skip inaccessible directories
    }
  }

  Future<String?> extractText(String filePath) async {
    String ext = p.extension(filePath).toLowerCase().replaceFirst('.', '');

    try {
      if (ext == 'txt') return await io.File(filePath).readAsString();
      if (ext == 'pdf') return await PdfExtractor.extractText(filePath);
      if (ext == 'docx') return await DocxExtractor.extractText(filePath);
      if (ext == 'pptx') return await PptxExtractor.extractText(filePath);
      if (ext == 'jpg' || ext == 'jpeg' || ext == 'png') return await ImageExtractor.extractText(filePath);
      
      return "Document: ${p.basename(filePath)}\nFormat: $ext\nText extraction not implemented.";
    } catch (e) {
      return "Document: ${p.basename(filePath)}\nExtraction failed: $e";
    }
  }

  Future<void> indexDocuments(List<String> paths) async {
    for (String path in paths) {
      io.File file = io.File(path);
      if (!file.existsSync()) continue;

      String name = p.basename(path);
      int size = file.lengthSync();
      DateTime modified = file.lastModifiedSync();
      String? content = await extractText(path);

      await database.insertDocument(
        DocumentsCompanion(
          filePath: drift.Value(path),
          name: drift.Value(name),
          size: drift.Value(size),
          modifiedDate: drift.Value(modified),
          contentText: drift.Value(content),
        ),
      );
    }
  }

  Future<bool> _requestStoragePermissions() async {
    var manageStatus = await Permission.manageExternalStorage.request();
    if (manageStatus.isGranted) return true;
    var storageStatus = await Permission.storage.request();
    if (storageStatus.isGranted) return true;
    if (manageStatus.isPermanentlyDenied || storageStatus.isPermanentlyDenied) await openAppSettings();
    return false;
  }

  Future<String?> _requestFolderSelection() async {
    try {
      return await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Select Folder to Scan',
        lockParentWindow: true,
        initialDirectory: '/storage/emulated/0',
      );
    } catch (e) {
      return null;
    }
  }

  Future<List<String>> _scanSelectedDirectory(String directory) async {
    List<String> paths = [];
    final extensions = {'pdf', 'docx', 'doc', 'txt', 'pptx', 'ppt', 'xlsx', 'xls', 'odt', 'rtf'};
    try {
      io.Directory dir = io.Directory(directory);
      if (dir.existsSync()) await _scanDirectory(dir, paths, extensions);
    } catch (e) {
      print('Error: $e');
    }
    return paths;
  }

  Future<List<String>> _scanPublicDirectories() async {
    List<String> paths = [];
    final extensions = {'pdf', 'docx', 'doc', 'txt', 'pptx', 'ppt', 'xlsx', 'xls', 'odt', 'rtf'};
    
    List<String> publicDirs = [
      '/storage/emulated/0/Documents',
      '/storage/emulated/0/Download',
      '/storage/emulated/0/Downloads',
      '/storage/emulated/0/DCIM',
      '/storage/emulated/0/Pictures',
      '/storage/emulated/0/WhatsApp/Media/WhatsApp Documents',
      '/storage/emulated/0/Telegram/Telegram Documents',
    ];

    for (String dirPath in publicDirs) {
      try {
        io.Directory dir = io.Directory(dirPath);
        if (dir.existsSync()) await _scanDirectory(dir, paths, extensions);
      } catch (e) {}
    }
    return paths;
  }

  Future<List<String>> _scanWithPermissions() async {
    List<String> paths = [];
    final extensions = {'pdf', 'docx', 'doc', 'txt', 'pptx', 'ppt', 'xlsx', 'xls', 'odt', 'rtf'};
    
    // Try multiple storage paths
    final storagePaths = [
      '/storage/emulated/0',
      '/storage/sdcard0',
      '/sdcard',
      '/mnt/sdcard',
    ];
    
    for (var storagePath in storagePaths) {
      try {
        io.Directory root = io.Directory(storagePath);
        if (root.existsSync()) {
          print('Scanning: $storagePath');
          await _scanDirectory(root, paths, extensions);
          break; // Use first accessible storage
        }
      } catch (e) {
        print('Cannot access $storagePath: $e');
      }
    }
    
    print('Total documents found: ${paths.length}');
    return paths;
  }

  Future<bool> _canAccessDirectory(String path) async {
    try {
      io.Directory(path).list();
      return true;
    } catch (e) {
      return false;
    }
  }
}
