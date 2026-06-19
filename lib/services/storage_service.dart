import 'dart:io';
import 'convert';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/vault_item.dart';

class StorageService {
  static const String _dbFileName = 'vault_db.json';

  Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  Future<File> get _dbFile async {
    final path = await _localPath;
    return File('$path/$_dbFileName');
  }

  // Read all Vault items from storage database
  Future<List<VaultItem>> loadVaultItems() async {
    try {
      final file = await _dbFile;
      if (!await file.exists()) {
        return [];
      }
      final contents = await file.readAsString();
      final List<dynamic> jsonList = json.decode(contents);
      return jsonList.map((j) => VaultItem.fromMap(j as Map<String, dynamic>)).toList();
    } catch (e) {
      return [];
    }
  }

  // Save list of Vault items back to database
  Future<void> saveVaultItems(List<VaultItem> items) async {
    final file = await _dbFile;
    final jsonList = items.map((i) => i.toMap()).toList();
    await file.writeAsString(json.encode(jsonList));
  }

  // Copy selected files to app private directory
  Future<VaultItem> importFile(String sourcePath, String originalName, bool isVideo) async {
    final path = await _localPath;
    final String secureId = DateTime.now().microsecondsSinceEpoch.toString();
    final extension = originalName.split('.').last;
    final destFileName = 'enc_$secureId.$extension';
    final destFilePath = '$path/$destFileName';

    // Copy file physically
    final File sourceFile = File(sourcePath);
    final File destFile = await sourceFile.copy(destFilePath);
    final int size = await destFile.length();

    final item = VaultItem(
      id: secureId,
      filePath: destFileName, // store relative path for platform independence
      originalName: originalName,
      isVideo: isVideo,
      dateAdded: DateTime.now(),
      fileSize: size,
    );

    final items = await loadVaultItems();
    items.add(item);
    await saveVaultItems(items);

    return item;
  }

  // Soft delete (moveToRecycleBin)
  Future<void> moveToRecycleBin(String id) async {
    final items = await loadVaultItems();
    final index = items.indexWhere((item) => item.id == id);
    if (index != -1) {
      items[index] = items[index].copyWith(
        isInRecycleBin: true,
        dateDeleted: DateTime.now(),
      );
      await saveVaultItems(items);
    }
  }

  // Restore file from recycle bin
  Future<void> restoreFromRecycleBin(String id) async {
    final items = await loadVaultItems();
    final index = items.indexWhere((item) => item.id == id);
    if (index != -1) {
      items[index] = items[index].copyWith(
        isInRecycleBin: false,
        dateDeleted: null,
      );
      await saveVaultItems(items);
    }
  }

  // Toggle favorite status
  Future<void> toggleFavorite(String id) async {
    final items = await loadVaultItems();
    final index = items.indexWhere((item) => item.id == id);
    if (index != -1) {
      items[index] = items[index].copyWith(
        isFavorite: !items[index].isFavorite,
      );
      await saveVaultItems(items);
    }
  }

  // Permanent Delete
  Future<void> permanentlyDelete(String id) async {
    final items = await loadVaultItems();
    final index = items.indexWhere((item) => item.id == id);
    if (index != -1) {
      final item = items[index];
      final path = await _localPath;
      final file = File('$path/${item.filePath}');
      if (await file.exists()) {
        await file.delete();
      }
      items.removeAt(index);
      await saveVaultItems(items);
    }
  }

  // Empty Recycle Bin
  Future<void> emptyRecycleBin() async {
    final items = await loadVaultItems();
    final toDelete = items.where((item) => item.isInRecycleBin).toList();
    final path = await _localPath;

    for (var item in toDelete) {
      final file = File('$path/${item.filePath}');
      if (await file.exists()) {
        await file.delete();
      }
    }

    final saved = items.where((item) => !item.isInRecycleBin).toList();
    await saveVaultItems(saved);
  }

  // Get File Object based on its path
  Future<File> getFileObject(String relativePath) async {
    final path = await _localPath;
    return File('$path/$relativePath');
  }

  // Export Backup: Returns a JSON representation of database + all files copied out
  Future<String> exportBackup(String exportDirPath) async {
    final path = await _localPath;
    final items = await loadVaultItems();
    
    // Simple backup format: copying database and files to an export directory
    final Directory backupDir = Directory('$exportDirPath/AmitSafe_Backup');
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }

    // Write db metadata
    final File backupDbFile = File('${backupDir.path}/$_dbFileName');
    await backupDbFile.writeAsString(json.encode(items.map((i) => i.toMap()).toList()));

    // Copy physical vault files
    for (var item in items) {
      final source = File('$path/${item.filePath}');
      if (await source.exists()) {
        await source.copy('${backupDir.path}/${item.filePath}');
      }
    }

    return backupDir.path;
  }

  // Restore Backup
  Future<void> restoreBackup(String backupPath) async {
    final path = await _localPath;
    final File backupDbFile = File('$backupPath/$_dbFileName');
    if (!await backupDbFile.exists()) {
      throw Exception('Vault database backup file not found at path');
    }

    final contents = await backupDbFile.readAsString();
    final List<dynamic> jsonList = json.decode(contents);
    final List<VaultItem> backupItems = jsonList.map((j) => VaultItem.fromMap(j)).toList();

    // Copy all files in backup to documents directory
    for (var item in backupItems) {
      final backupAssetFile = File('$backupPath/${item.filePath}');
      if (await backupAssetFile.exists()) {
        await backupAssetFile.copy('$path/${item.filePath}');
      }
    }

    // Save database
    final existingItems = await loadVaultItems();
    // Merge: Filter out duplicates based on ID
    final Map<String, VaultItem> merged = {};
    for (var item in existingItems) {
      merged[item.id] = item;
    }
    for (var item in backupItems) {
      merged[item.id] = item;
    }

    await saveVaultItems(merged.values.toList());
  }
}
