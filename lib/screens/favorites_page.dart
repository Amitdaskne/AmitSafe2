import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import 'package:path_provider/path_provider.dart';
import '../models/vault_item.dart';
import '../services/storage_service.dart';
import 'image_viewer.dart';
import 'video_player_page.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final _storageService = StorageService();
  List<VaultItem> _favoriteItems = [];
  bool _isLoading = true;
  final Map<String, String> _thumbnailCache = {};

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() {
      _isLoading = true;
    });
    final items = await _storageService.loadVaultItems();
    final favorites = items.where((i) => i.isFavorite && !i.isInRecycleBin).toList();
    setState(() {
      _favoriteItems = favorites;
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

  void _removeFavorite(String id) async {
    await _storageService.toggleFavorite(id);
    _loadFavorites();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Removed from favorites'), duration: Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.favorite, color: Colors.redAccent, size: 24),
                      const SizedBox(width: 8),
                      const Text(
                        'FAVORITES',
                        style: TextStyle(
                          fontFamily: 'Space Grotesk',
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_favoriteItems.length} liked files',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ),

            // Content Grid
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _favoriteItems.isEmpty
                      ? _buildEmptyState()
                      : _buildStaggeredGrid(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaggeredGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: MasonryGridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        itemCount: _favoriteItems.length,
        itemBuilder: (context, index) {
          final item = _favoriteItems[index];

          return GestureDetector(
            onTap: () {
              if (item.isVideo) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => VideoPlayerPage(item: item)),
                ).then((_) => _loadFavorites());
              } else {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ImageViewer(item: item)),
                ).then((_) => _loadFavorites());
              }
            },
            child: Hero(
              tag: 'favorite_item_${item.id}',
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.08),
                    width: 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: AspectRatio(
                  aspectRatio: item.isVideo ? 0.75 : 1.0,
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

                      // Overlay Gradient
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.4),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Remove Favorite Icon
                      Positioned(
                        top: 8,
                        right: 8,
                        child: GestureDetector(
                          onTap: () => _removeFavorite(item.id),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withOpacity(0.6),
                            ),
                            child: const Icon(
                              Icons.favorite,
                              color: Colors.redAccent,
                              size: 16,
                            ),
                          ),
                        ),
                      ),

                      // Video Badge
                      if (item.isVideo)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Icon(Icons.play_arrow, size: 10, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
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
            Icons.favorite_border,
            size: 80,
            color: Colors.white.withOpacity(0.08),
          ),
          const SizedBox(height: 16),
          const Text(
            'Keep Favorites Secure',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Double-tap or toggle favorites option inside viewer',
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
