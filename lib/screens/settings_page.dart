import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_windowmanager/flutter_windowmanager.dart';
import '../services/security_service.dart';
import '../services/storage_service.dart';
import 'recycle_bin_page.dart';

class SettingsPage extends StatefulWidget {
  final VoidCallback onLockNow;

  const SettingsPage({
    super.key,
    required this.onLockNow,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _securityService = SecurityService();
  final _storageService = StorageService();

  // Settings properties
  bool _screenshotProtection = true;
  bool _autoLock = true;
  bool _amoledTheme = true;

  // Storage Stats
  int _totalFilesCount = 0;
  int _imagesCount = 0;
  int _videosCount = 0;
  double _totalStorageMb = 0.0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _calculateStats();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _screenshotProtection = prefs.getBool('screenshot_protection') ?? true;
      _autoLock = prefs.getBool('auto_lock') ?? true;
      _amoledTheme = prefs.getBool('amoled_theme') ?? true;
    });
  }

  Future<void> _calculateStats() async {
    final items = await _storageService.loadVaultItems();
    int imgCount = 0;
    int vidCount = 0;
    int totalBytes = 0;

    for (var item in items) {
      if (item.isVideo) {
        vidCount++;
      } else {
        imgCount++;
      }
      totalBytes += item.fileSize;
    }

    setState(() {
      _totalFilesCount = items.length;
      _imagesCount = imgCount;
      _videosCount = vidCount;
      _totalStorageMb = totalBytes / (1024 * 1024);
    });
  }

  void _toggleScreenshotProtection(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('screenshot_protection', val);
    setState(() {
      _screenshotProtection = val;
    });

    if (val) {
      await FlutterWindowManager.addFlags(FlutterWindowManager.FLAG_SECURE);
    } else {
      await FlutterWindowManager.clearFlags(FlutterWindowManager.FLAG_SECURE);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(val ? 'Screenshot protection enabled' : 'Screenshot protection disabled')),
    );
  }

  void _toggleAutoLock(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_lock', val);
    setState(() {
      _autoLock = val;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(val ? 'Auto Lock enabled' : 'Auto Lock disabled')),
    );
  }

  void _triggerChangePinFlow() {
    String currentPinInput = '';
    String newPinInput = '';
    String confirmPinInput = '';

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF141414),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: Colors.white.withOpacity(0.08)),
              ),
              title: Row(
                children: [
                  Icon(Icons.lock_outline, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  const Text('Change PIN', style: TextStyle(color: Colors.white, fontFamily: 'Space Grotesk')),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Verify Current PIN
                    TextField(
                      onChanged: (val) => setDialogState(() => currentPinInput = val),
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      style: const TextStyle(color: Colors.white),
                      decoration: _dialogInputDecoration('Current 4-digit PIN'),
                    ),
                    const SizedBox(height: 12),
                    // Enter New PIN
                    TextField(
                      onChanged: (val) => setDialogState(() => newPinInput = val),
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      style: const TextStyle(color: Colors.white),
                      decoration: _dialogInputDecoration('New 4-digit PIN'),
                    ),
                    const SizedBox(height: 12),
                    // Confirm New PIN
                    TextField(
                      onChanged: (val) => setDialogState(() => confirmPinInput = val),
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      style: const TextStyle(color: Colors.white),
                      decoration: _dialogInputDecoration('Confirm New PIN'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (currentPinInput.length < 4 || newPinInput.length < 4 || confirmPinInput.length < 4) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('All PIN fields must be 4 digits')),
                      );
                      return;
                    }

                    if (newPinInput != confirmPinInput) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('New PIN and Confirm PIN do not match')),
                      );
                      return;
                    }

                    try {
                      await _securityService.changePin(currentPinInput, newPinInput);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('PIN changed successfully!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString()), backgroundColor: Colors.redAccent),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                  ),
                  child: const Text('Save', style: TextStyle(color: Colors.black)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  InputDecoration _dialogInputDecoration(String hint) {
    return InputDecoration(
      labelText: hint,
      labelStyle: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
      counterText: "",
      filled: true,
      fillColor: Colors.white.withOpacity(0.04),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }

  void _exportDatabaseBackup() async {
    String? selectedDirectory = await FilePicker.platform.getDirectoryPath();
    if (selectedDirectory != null) {
      try {
        final backupFolder = await _storageService.exportBackup(selectedDirectory);
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF141414),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.white.withOpacity(0.08)),
            ),
            title: const Text('Backup Created', style: TextStyle(color: Colors.white)),
            content: Text(
              'Your secure data metadata and media items are saved to:\n\n$backupFolder',
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primary),
                child: const Text('OK', style: TextStyle(color: Colors.black)),
              )
            ],
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup Failed: ${e.toString()}')),
        );
      }
    }
  }

  void _restoreDatabaseBackup() async {
    String? selectedDirectory = await FilePicker.platform.getDirectoryPath();
    if (selectedDirectory != null) {
      try {
        await _storageService.restoreBackup(selectedDirectory);
        _calculateStats();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup Restored Successfully!', backgroundColor: Colors.green)),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error restoring backup: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Settings Title Banner
              Row(
                children: [
                  Icon(Icons.tune, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  const Text(
                    'SETTINGS',
                    style: TextStyle(
                      fontFamily: 'Space Grotesk',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.5,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ACCOUNT & ACTION SECTION
              _sectionHeader('ACCOUNT'),
              Card(
                child: Column(
                  children: [
                    _settingsTile(
                      icon: Icons.pin,
                      title: 'Change Secure PIN',
                      subtitle: 'Verify old PIN to save new passcode',
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white30),
                      onTap: _triggerChangePinFlow,
                    ),
                    const Divider(color: Colors.white10, height: 1),
                    _settingsTile(
                      icon: Icons.power_settings_new,
                      title: 'Lock Vault Now',
                      subtitle: 'Close vault database session and lock app',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'LOCK',
                          style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      onTap: widget.onLockNow,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // SECURITY CONFIGS SECTION
              _sectionHeader('SECURITY'),
              Card(
                child: Column(
                  children: [
                    _settingsSwitchTile(
                      icon: Icons.screenshot_outlined,
                      title: 'Screenshot Protection',
                      subtitle: 'Block screenshots and conceal preview in recent apps',
                      value: _screenshotProtection,
                      onChanged: _toggleScreenshotProtection,
                    ),
                    const Divider(color: Colors.white10, height: 1),
                    _settingsSwitchTile(
                      icon: Icons.hourglass_top_outlined,
                      title: 'Auto Lock on Background',
                      subtitle: 'Lock app immediately when switching apps',
                      value: _autoLock,
                      onChanged: _toggleAutoLock,
                    ),
                    const Divider(color: Colors.white10, height: 1),
                    _settingsTile(
                      icon: Icons.delete_sweep_outlined,
                      title: 'Recycle Bin',
                      subtitle: 'Manage and restore soft-deleted items',
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white30),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const RecycleBinPage()),
                        ).then((_) => _calculateStats());
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // STORAGE USAGE INFO CARD
              _sectionHeader('STORAGE & USAGE'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _statItem(label: 'Total Files', count: '$_totalFilesCount'),
                          _statItem(label: 'Images', count: '$_imagesCount'),
                          _statItem(label: 'Videos', count: '$_videosCount'),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Storage Used', style: TextStyle(color: Colors.white54, fontSize: 13)),
                          Text(
                            '${_totalStorageMb.toStringAsFixed(2)} MB',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (_totalStorageMb / 100).clamp(0.01, 1.0), // mock cap of 100MB
                          color: Theme.of(context).colorScheme.primary,
                          backgroundColor: Colors.white.withOpacity(0.05),
                          minHeight: 6,
                        ),
                      )
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // BACKUP & RESTORE SECTION
              _sectionHeader('BACKUP & SYNC'),
              Card(
                child: Column(
                  children: [
                    _settingsTile(
                      icon: Icons.cloud_upload_outlined,
                      title: 'Export Local Backup',
                      subtitle: 'Copy database metadata and physical vault assets',
                      trailing: const Icon(Icons.upload_file_outlined, size: 18, color: Colors.white54),
                      onTap: _exportDatabaseBackup,
                    ),
                    const Divider(color: Colors.white10, height: 1),
                    _settingsTile(
                      icon: Icons.settings_backup_restore,
                      title: 'Restore Secure Backup',
                      subtitle: 'Import previously exported AmitSafe directory',
                      trailing: const Icon(Icons.download_for_offline_outlined, size: 18, color: Colors.white54),
                      onTap: _restoreDatabaseBackup,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // APPEARANCE CONFIGS SECTION
              _sectionHeader('APPEARANCE'),
              Card(
                child: Column(
                  children: [
                    _settingsSwitchTile(
                      icon: Icons.star_border_outlined,
                      title: 'Black AMOLED Theme',
                      subtitle: 'Deeper black level optimizing battery usage',
                      value: _amoledTheme,
                      onChanged: (val) {
                        setState(() {
                          _amoledTheme = val;
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ABOUT BANNER
              Center(
                child: Column(
                  children: [
                    Text(
                      'AMITSAFE • PORTABLE SECURE SAFE',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 2,
                        color: Colors.white.withOpacity(0.3),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Version 1.0.0 (Release Build)',
                      style: TextStyle(
                        fontSize: 9,
                        color: Colors.white.withOpacity(0.2),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Developer: Amit Das (com.amitdas.amitsafe)',
                      style: TextStyle(
                        fontSize: 9,
                        color: Colors.white.withOpacity(0.2),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0, bottom: 8.0),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.white.withOpacity(0.4),
          fontWeight: FontWeight.bold,
          fontSize: 11,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget trailing,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.white.withOpacity(0.7)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.white)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.4))),
      trailing: trailing,
      onTap: onTap,
    );
  }

  Widget _settingsSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, color: Colors.white.withOpacity(0.7)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.white)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.4))),
      value: value,
      onChanged: onChanged,
      activeColor: Theme.of(context).colorScheme.primary,
    );
  }

  Widget _statItem({required String label, required String count}) {
    return Column(
      children: [
        Text(
          count,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.white.withOpacity(0.4),
          ),
        ),
      ],
    );
  }
}
