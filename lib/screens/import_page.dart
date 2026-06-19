import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/storage_service.dart';

class ImportPage extends StatefulWidget {
  final VoidCallback onImportCompleted;
  const ImportPage({super.key, required this.onImportCompleted});

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> with SingleTickerProviderStateMixin {
  final _storageService = StorageService();
  bool _isImporting = false;
  double _importProgress = 0.0;
  int _totalFiles = 0;
  int _currentFileIndex = 0;
  bool _successState = false;

  late AnimationController _successController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _successController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _successController,
      curve: Curves.elasticOut,
    );
  }

  @override
  void dispose() {
    _successController.dispose();
    super.dispose();
  }

  Future<void> _startFileImport(bool isVideo) async {
    HapticFeedback.mediumImpact();
    
    // 1. Storage Permission Handling
    final permissionStatus = await _requestStoragePermission();
    if (!permissionStatus) {
      _showPermissionDeniedDialog();
      return;
    }

    // 2. Multi-file Picker
    try {
      final result = await FilePicker.platform.pickFiles(
        type: isVideo ? FileType.video : FileType.image,
        allowMultiple: true,
      );

      if (result == null || result.files.isEmpty) {
        return; // User canceled picker
      }

      final pickedFiles = result.files;
      setState(() {
        _isImporting = true;
        _successState = false;
        _totalFiles = pickedFiles.length;
        _currentFileIndex = 0;
        _importProgress = 0.0;
      });

      // 3. Process Import File by File (Private App Storage Copy)
      for (int i = 0; i < pickedFiles.length; i++) {
        final pickedFile = pickedFiles[i];
        if (pickedFile.path != null) {
          await _storageService.importFile(
            pickedFile.path!,
            pickedFile.name,
            isVideo,
          );
        }

        setState(() {
          _currentFileIndex = i + 1;
          _importProgress = (i + 1) / pickedFiles.length;
        });

        // Small delay to simulate smooth progress transition
        await Future.delayed(const Duration(milliseconds: 300));
      }

      // Complete successfully
      setState(() {
        _isImporting = false;
        _successState = true;
      });
      _successController.forward();
      HapticFeedback.heavyImpact();

      // Automatically pop and switch back
      await Future.delayed(const Duration(seconds: 2));
      widget.onImportCompleted();

    } catch (e) {
      setState(() {
        _isImporting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Media import failed: ${e.toString()}'), backgroundColor: Colors.red),
      );
    }
  }

  Future<bool> _requestStoragePermission() async {
    // Android SDK 33+ uses photos & videos permissions
    if (await Permission.photos.isGranted || await Permission.videos.isGranted) {
      return true;
    }

    if (await Permission.storage.isGranted) {
      return true;
    }

    final Map<Permission, PermissionStatus> statuses = await [
      Permission.photos,
      Permission.videos,
      Permission.storage,
    ].request();

    return statuses[Permission.photos] == PermissionStatus.granted ||
        statuses[Permission.videos] == PermissionStatus.granted ||
        statuses[Permission.storage] == PermissionStatus.granted;
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF141414),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        title: const Text('Permission Required', style: TextStyle(color: Colors.white)),
        content: const Text(
          'AmitSafe needs storage permissions to select and import files into private app vault.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
            ),
            child: const Text('AppSettings', style: TextStyle(color: Colors.black)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: _isImporting
                ? _buildImportProgressView()
                : _successState
                    ? _buildSuccessView()
                    : _buildOptionSelectionView(),
          ),
        ),
      ),
    );
  }

  Widget _buildOptionSelectionView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.fingerprint,
          size: 72,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 24),
        const Text(
          'SECURE YOUR MEDIA',
          style: TextStyle(
            fontFamily: 'Space Grotesk',
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: 3,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Select media files on device. They will be copied into private storage and deleted safely from system gallery based on your choice.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: Colors.white.withOpacity(0.55),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 48),

        // Import Photos Card
        _buildImportCard(
          icon: Icons.image_outlined,
          title: 'SECURE PHOTOS',
          subtitle: 'Import images to private storage',
          onTap: () => _startFileImport(false),
          accentColor: Theme.of(context).colorScheme.primary,
        ),

        const SizedBox(height: 20),

        // Import Videos Card
        _buildImportCard(
          icon: Icons.video_library_outlined,
          title: 'SECURE VIDEOS',
          subtitle: 'Import clips to private storage',
          onTap: () => _startFileImport(true),
          accentColor: Theme.of(context).colorScheme.secondary,
        ),
      ],
    );
  }

  Widget _buildImportCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color accentColor,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E).withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.06),
          width: 1.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: accentColor.withOpacity(0.12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    icon,
                    size: 32,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Space Grotesk',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withOpacity(0.4),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.white.withOpacity(0.3),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImportProgressView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              height: 120,
              width: 120,
              child: CircularProgressIndicator(
                value: _importProgress,
                strokeWidth: 4,
                color: Theme.of(context).colorScheme.primary,
                backgroundColor: Colors.white.withOpacity(0.05),
              ),
            ),
            Column(
              children: [
                Text(
                  '${(_importProgress * 100).toInt()}%',
                  style: const TextStyle(
                    fontFamily: 'Space Grotesk',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '$_currentFileIndex / $_totalFiles',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 32),
        const Text(
          'SECURING MEDIA...',
          style: TextStyle(
            fontFamily: 'Space Grotesk',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Copying and encrypting assets to private sandbox. Do not shutdown or back press.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withOpacity(0.4),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView() {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 100,
            width: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.12),
              border: Border.all(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
            ),
            child: Icon(
              Icons.check_circle_outline,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'VAULT SECURED',
            style: TextStyle(
              fontFamily: 'Space Grotesk',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 2.5,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$_totalFiles media files imported successfully!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withOpacity(0.55),
            ),
          ),
        ],
      ),
    );
  }
}
