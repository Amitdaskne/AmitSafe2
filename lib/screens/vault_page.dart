import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import '../models/vault_item.dart';
import '../services/storage_service.dart';
import 'image_viewer.dart';
import 'video_player_page.dart';

class VaultPage extends StatefulWidget {
  const VaultPage({super.key});

  @override
  State<VaultPage> createState() => _VaultPageState();
}

class _VaultPageState extends State<VaultPage> {
  final _storageService = StorageService();
  List<VaultItem> _allVaultItems = [];
  List<VaultItem> _displayedItems = [];
  bool _isLoading = true;

  // Searching, Sorting, Filtering
  final TextEditingController _searchController = TextEditingController();
  String _filterType = 'all'; // 'all', 'images', 'videos'
  String _sortOrder = 'newest'; // 'newest', 'oldest'

  // Multi select
  bool _isSelectionMode = false;
  final Set<String> _selectedIds = {};

  final Map<String, String> _thumbnailCache = {};

  @override
  void initState() {
    super.initState();
    _loadItems();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    setState(() {
      _isLoading = true;
    });
    final items = await _storageService.loadVaultItems();
    // Only display items not in the recycle bin
    final activeItems = items.where((i) => !i.isInRecycleBin).toList();

    setState(() {
      _allVaultItems = activeItems;
      _isLoading = false;
    });
    _filterAndSort();
  }

  void _onSearchChanged() {
    _filterAndSort();
  }

  void _filterAndSort() {
    List<VaultItem> filtered = List.from(_allVaultItems);

    // Filter by type
    if (_filterType == 'images') {
      filtered = filtered.where((i) => !i.isVideo).toList();
    } else if (_filterType == 'videos') {
      filtered = filtered.where((i) => i.isVideo).toList();
    }

    // Filter by search query
    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      filtered = filtered.where((i) => i.originalName.toLowerCase().contains(query)).toList();
    }

    // Sort
    if (_sortOrder == 'newest') {
      filtered.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    } else {
      filtered.sort((a, b) => a.dateAdded.compareTo(b.dateAdded));
    }

    setState(() {
      _displayedItems = filtered;
    });
  }

  void _toggleSelection(String id) {
    HapticFeedback.lightImpact();
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
        if (_selectedIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _startSelectionMode(String id) {
    HapticFeedback.mediumImpact();
    setState(() {
      _isSelectionMode = true;
      _selectedIds.add(id);
    });
  }

  void _clearSelection() {
    setState(() {
      _isSelectionMode = false;
      _selectedIds.clear();
    });
  }

  void _toggleFavoriteSelected() async {
    HapticFeedback.mediumImpact();
    for (var id in _selectedIds) {
      await _storageService.toggleFavorite(id);
    }
    _clearSelection();
    _loadItems();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Favorites status updated')),
    );
  }

  void _deleteSelected() async {
    HapticFeedback.mediumImpact();
    for (var id in _selectedIds) {
      // Soft-delete: move to bin
      await _storageService.moveToRecycleBin(id);
    }
    _clearSelection();
    _loadItems();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Items moved to Recycle Bin')),
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadItems,
          color: Theme.of(context).colorScheme.primary,
          backgroundColor: const Color(0xFF1E1E1E),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              _buildHeader(),

              // Search Bar & Filter options
              if (!_isSelectionMode) _buildSearchAndFilters(),

              const SizedBox(height: 8),

              // Grid Content
              Expanded(
                child: _isLoading
                    ? _buildShimmerGrid()
                    : _displayedItems.isEmpty
                        ? _buildEmptyState()
                        : _buildStaggeredGrid(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_isSelectionMode) ...[
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: _clearSelection,
                ),
                const SizedBox(width: 8),
                Text(
                  '${_selectedIds.length} Selected',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.favorite_border, color: Colors.white),
                  onPressed: _toggleFavoriteSelected,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: _deleteSelected,
                ),
              ],
            ),
          ] else ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.shield,
                      color: Theme.of(context).colorScheme.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'SECURE VAULT',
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
                  '${_allVaultItems.length} secured items',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
              ],
            ),
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: IconButton(
                icon: Icon(Icons.refresh, color: Colors.white.withOpacity(0.8)),
                onPressed: _loadItems,
              ),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        children: [
          // Search input
          TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Search files...',
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
              prefixIcon: Icon(Icons.search, color: Colors.white.withOpacity(0.6)),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white),
                      onPressed: () => _searchController.clear(),
                    )
                  : null,
              filled: true,
              fillColor: const Color(0xFF1E1E1E).withOpacity(0.5),
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.05)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.primary.withOpacity(0.7)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Filter Chips and Sort
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _filterChip('all', 'All'),
                  const SizedBox(width: 8),
                  _filterChip('images', 'Images'),
                  const SizedBox(width: 8),
                  _filterChip('videos', 'Videos'),
                ],
              ),
              // Sort dropdown
              PopupMenuButton<String>(
                icon: Icon(Icons.sort, color: Theme.of(context).colorScheme.primary),
                color: const Color(0xFF1A1A1A),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.white.withOpacity(0.08)),
                ),
                onSelected: (String order) {
                  setState(() {
                    _sortOrder = order;
                  });
                  _filterAndSort();
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'newest',
                    child: Text('Newest first', style: TextStyle(color: Colors.white)),
                  ),
                  const PopupMenuItem<String>(
                    value: 'oldest',
                    child: Text('Oldest first', style: TextStyle(color: Colors.white)),
                  ),
                ],
              )
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String type, String label) {
    bool isSelected = _filterType == type;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (bool selected) {
        if (selected) {
          setState(() {
            _filterType = type;
          });
          _filterAndSort();
        }
      },
      selectedColor: Theme.of(context).colorScheme.primary.withOpacity(0.12),
      backgroundColor: const Color(0xFF141414),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? Theme.of(context).colorScheme.primary : Colors.white.withOpacity(0.5),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected ? Theme.of(context).colorScheme.primary.withOpacity(0.3) : Colors.white.withOpacity(0.04),
        ),
      ),
      showCheckmark: false,
    );
  }

  Widget _buildStaggeredGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: MasonryGridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        itemCount: _displayedItems.length,
        itemBuilder: (context, index) {
          final item = _displayedItems[index];
          final bool isSelected = _selectedIds.contains(item.id);

          return GestureDetector(
            onLongPress: () => _startSelectionMode(item.id),
            onTap: () {
              if (_isSelectionMode) {
                _toggleSelection(item.id);
              } else {
                _openViewer(item);
              }
            },
            child: Hero(
              tag: 'vault_item_${item.id}',
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Colors.white.withOpacity(0.08),
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                            blurRadius: 10,
                            spreadRadius: 1,
                          )
                        ]
                      : [],
                ),
                clipBehavior: Clip.antiAlias,
                child: AspectRatio(
                  aspectRatio: item.isVideo ? 0.75 : 1.0, // Stagger files beautifully
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Loading image / thumbnail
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
                                return Container(
                                  color: Colors.grey[900],
                                  child: const Center(
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                );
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

                      // Overlay gradients and badges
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

                      // Video Indicator Badge
                      if (item.isVideo)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.play_arrow, size: 12, color: Colors.white),
                                SizedBox(width: 2),
                                Text(
                                  'VIDEO',
                                  style: TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Favorite Badge
                      if (item.isFavorite)
                        const Positioned(
                          top: 8,
                          right: 8,
                          child: Icon(
                            Icons.favorite,
                            color: Colors.redAccent,
                            size: 16,
                          ),
                        ),

                      // Indicator checkbox in selection mode
                      if (_isSelectionMode)
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.black.withOpacity(0.5),
                              border: Border.all(color: Colors.white, width: 1.5),
                            ),
                            width: 20,
                            height: 20,
                            child: isSelected
                                ? const Icon(Icons.check, size: 12, color: Colors.black)
                                : null,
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

  void _openViewer(VaultItem item) {
    if (item.isVideo) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => VideoPlayerPage(item: item),
        ),
      ).then((_) => _loadItems());
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImageViewer(item: item),
        ),
      ).then((_) => _loadItems());
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            Icon(
              Icons.shield_outlined,
              size: 80,
              color: Colors.white.withOpacity(0.12),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Secured Media Yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap Import to pick and secure personal assets',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: 6,
        itemBuilder: (context, index) {
          return Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E).withOpacity(0.5),
              borderRadius: BorderRadius.circular(16),
            ),
          );
        },
      ),
    );
  }
}
