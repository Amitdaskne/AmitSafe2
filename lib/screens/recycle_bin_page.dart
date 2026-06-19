import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';
import '../models/vault_item.dart';
import '../services/storage_service.dart';

class RecycleBinPage extends StatefulWidget {
  const RecycleBinPage({super.key});

  @override
  State<RecycleBinPage> createState() => _RecycleBinPageState();
}

class _RecycleBinPageState extends State<RecycleBinPage> {
  final _storageService = StorageService();
  List<VaultItem> _deletedItems = [];
  bool _isLoading = true;
  final Map<String, String> _thumbnailCache = {};

  @override
  void initState() {
    super.initState();
    _loadDeletedItems();
  }

  Future<void> _loadDeletedItems() async {
    setState(() {
      _isLoading = true;
    });
    final items = await _storageService.loadVaultItems();
    final deleted = items.where((i) => i.isInRecycleBin).toList();
    setState(() {
      _deletedItems = deleted;
      _isLoading = false;
    });
  }

  Future<String?> _getVideoThumbnail(VaultItem item) async {
    if (_thumbnailCache.containsKey(item.id)) {
      return _thumbnailCache[item.id];
    }

    final File physicalFile = await _storageService.getFileObject(item.filePath);
    final thumbPath = await VideoThumbnail.thumbnailFile(
      video: physicalFile.path,
      thumbnailPath: (await getTemporaryDirectory()).path,
      imageFormat: ImageFormat.JPEG,
      maxHeight: 120,
      quality: 75,
    );

    if (thumbPath != null) {
      _thumbnailCache[item.id] = thumbPath;
    }
    return thumbPath;
  }

  void _restoreItem(String id) async {
    await _storageService.restoreFromRecycleBin(id);
    _loadDeletedItems();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Item restored successfully')),
    );
  }

  void _permanentlyDeleteItem(String id) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF141414),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        title: const Text('Delete Permanently', style: TextStyle(color: Colors.white)),
        content: const Text(
          'This dynamic resource will be permanently erased. This operation cannot be undone.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _storageService.permanentlyDelete(id);
              _loadDeletedItems();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Item deleted permanently')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _emptyRecycleBin() async {
    if (_deletedItems.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF141414),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        title: const Text('Empty Recycle Bin', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to permanently erase all items in recycle bin? This action is irreversible.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _storageService.emptyRecycleBin();
              _loadDeletedItems();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Recycle bin emptied')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Empty All', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text(
          'RECYCLE BIN',
          style: TextStyle(
            fontFamily: 'Space Grotesk',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
            color: Colors.white,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_deletedItems.isNotEmpty)
            TextButton.icon(
              icon: const Icon(Icons.delete_forever, color: Colors.redAccent, size: 18),
              label: const Text('Empty', style: TextStyle(color: Colors.redAccent)),
              onPressed: _emptyRecycleBin,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _deletedItems.isEmpty
              ? _buildEmptyState()
              : _buildDeletedGrid(),
    );
  }

  Widget _buildDeletedGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.85,
        ),
        itemCount: _deletedItems.length,
        itemBuilder: (context, index) {
          final item = _deletedItems[index];

          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withOpacity(0.08),
                width: 1,
              ),
              color: const Color(0xFF141414),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      item.isVideo
                          ? FutureBuilder<String?>(
                              future: _getVideoThumbnail(item),
                              builder: (context, snapshot) {
                                if (snapshot.hasData && snapshot.data != null) {
                                  return Image.file(
                                    File(snapshot.data!),
                                    fit: BoxFit.cover,
                                  );
                                }
                                return Container(color: Colors.grey[900]);
                              },
                            )
                          : FutureBuilder<File>(
                              future: _storageService.getFileObject(item.filePath),
                              builder: (context, snapshot) {
                                if (snapshot.hasData) {
                                  return Image.file(
                                    snapshot.data!,
                                    fit: BoxFit.cover,
                                  );
                                }
                                return Container(color: Colors.grey[900]);
                              },
                            ),
                      Container(
                        color: Colors.black.withOpacity(0.3),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Restore Icon
                      IconButton(
                        icon: Icon(Icons.settings_backup_restore, color: Theme.of(context).colorScheme.primary),
                        onPressed: () => _restoreItem(item.id),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      // Permanent delete
                      IconButton(
                        icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                        onPressed: () => _permanentlyDeleteItem(item.id),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.delete_outline,
            size: 80,
            color: Colors.white.withOpacity(0.08),
          ),
          const SizedBox(height: 16),
          const Text(
            'Recycle Bin is Empty',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Deleted vault files remain here for safety',
            style: TextStyle(
              color: Colors.white.withOpacity(0.4),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
