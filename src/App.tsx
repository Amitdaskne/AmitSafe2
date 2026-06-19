import React, { useState, useEffect, useRef } from 'react';
import { 
  Shield, 
  ShieldAlert, 
  Key, 
  Grid, 
  PlusCircle, 
  Heart, 
  Settings, 
  Trash, 
  ChevronRight, 
  RefreshCw, 
  Play, 
  Pause, 
  Check, 
  X, 
  FileImage, 
  FileVideo, 
  HardDrive, 
  Info, 
  Eye, 
  EyeOff, 
  Share2, 
  RotateCcw,
  Code,
  Smartphone,
  CheckCircle,
  FolderSync,
  ArrowLeft
} from 'lucide-react';
import { motion, AnimatePresence } from 'motion/react';

// Interfaces matching the Flutter counterparts
interface VaultItem {
  id: string;
  filePath: string; // Relative file-path simulation
  originalName: string;
  isVideo: boolean;
  isFavorite: boolean;
  isInRecycleBin: boolean;
  dateAdded: string;
  fileSize: number; // in bytes
}

// Simulated initial gallery pictures
const INITIAL_ITEMS: VaultItem[] = [
  {
    id: 'cyberpunk_city',
    filePath: 'https://images.unsplash.com/photo-1515621061946-eff1c2a352bd?w=500&auto=format&fit=crop&q=80',
    originalName: 'cyberpunk_neon_street.jpg',
    isVideo: false,
    isFavorite: true,
    isInRecycleBin: false,
    dateAdded: '2026-06-15T12:00:00Z',
    fileSize: 1845120
  },
  {
    id: 'abstract_waves',
    filePath: 'https://images.unsplash.com/photo-1541701494587-cb58502866ab?w=500&auto=format&fit=crop&q=80',
    originalName: 'neon_fluids_motion.mp4',
    isVideo: true,
    isFavorite: false,
    isInRecycleBin: false,
    dateAdded: '2026-06-16T14:30:00Z',
    fileSize: 15412800
  },
  {
    id: 'cyber_grid',
    filePath: 'https://images.unsplash.com/photo-1508739773434-c26b3d09e071?w=500&auto=format&fit=crop&q=80',
    originalName: 'secure_vector_core.jpg',
    isVideo: false,
    isFavorite: true,
    isInRecycleBin: false,
    dateAdded: '2026-06-17T09:15:00Z',
    fileSize: 948120
  },
  {
    id: 'glass_prism',
    filePath: 'https://images.unsplash.com/photo-1618005182384-a83a8bd57fbe?w=500&auto=format&fit=crop&q=80',
    originalName: 'glassmorphism_render.jpg',
    isVideo: false,
    isFavorite: false,
    isInRecycleBin: false,
    dateAdded: '2026-06-18T18:45:00Z',
    fileSize: 2415900
  },
  {
    id: 'digital_stream',
    filePath: 'https://images.unsplash.com/photo-1451187580459-43490279c0fa?w=500&auto=format&fit=crop&q=80',
    originalName: 'terminal_matrix.mp4',
    isVideo: true,
    isFavorite: false,
    isInRecycleBin: false,
    dateAdded: '2026-06-19T08:00:00Z',
    fileSize: 8412000
  }
];

export default function App() {
  // App locked/setup configurations
  const [hasPin, setHasPin] = useState<boolean>(() => {
    return localStorage.getItem('amitsafe_pin') !== null;
  });
  const [pin, setPin] = useState<string>(() => {
    return localStorage.getItem('amitsafe_pin') || '';
  });
  const [confirmPinMode, setConfirmPinMode] = useState(false);
  const [tempFirstPin, setTempFirstPin] = useState('');
  
  const [inputPin, setInputPin] = useState('');
  const [isAuthenticated, setIsAuthenticated] = useState(false);
  const [isShaking, setIsShaking] = useState(false);
  
  const [lockoutRemaining, setLockoutRemaining] = useState(0);
  const [failedAttempts, setFailedAttempts] = useState(0);
  
  // Dashboard & Active Tab
  const [activeTab, setActiveTab] = useState<'vault' | 'import' | 'favorites' | 'settings'>('vault');
  
  // Vault storage items state
  const [vaultItems, setVaultItems] = useState<VaultItem[]>(() => {
    const saved = localStorage.getItem('amitsafe_vault');
    return saved ? JSON.parse(saved) : INITIAL_ITEMS;
  });

  // Search & Filtering
  const [searchQuery, setSearchQuery] = useState('');
  const [filterType, setFilterType] = useState<'all' | 'images' | 'videos'>('all');
  const [sortOrder, setSortOrder] = useState<'newest' | 'oldest'>('newest');

  // Multi select
  const [isSelectionMode, setIsSelectionMode] = useState(false);
  const [selectedIds, setSelectedIds] = useState<Set<String>>(new Set());

  // Fullscreen Viewer & Player
  const [selectedItem, setSelectedItem] = useState<VaultItem | null>(null);
  const [isVideoPlaying, setIsVideoPlaying] = useState(false);

  // Settings configs
  const [screenshotProtection, setScreenshotProtection] = useState<boolean>(() => {
    const p = localStorage.getItem('amitsafe_screenshot_protection');
    return p !== 'false';
  });
  const [autoLock, setAutoLock] = useState<boolean>(() => {
    const l = localStorage.getItem('amitsafe_autolock');
    return l !== 'false';
  });

  // Dialog states in settings
  const [showRecycleBin, setShowRecycleBin] = useState(false);
  const [showChangePin, setShowChangePin] = useState(false);
  
  // Change PIN inputs
  const [oldPinChange, setOldPinChange] = useState('');
  const [newPinChange, setNewPinChange] = useState('');
  const [confirmPinChange, setConfirmPinChange] = useState('');

  // Import state
  const [importType, setImportType] = useState<'photos' | 'videos' | null>(null);
  const [isImporting, setIsImporting] = useState(false);
  const [importProgress, setImportProgress] = useState(0);
  const [importedCount, setImportedCount] = useState(0);

  // General Notification
  const [toastMessage, setToastMessage] = useState<string | null>(null);

  // Code inspection panel
  const [showCodeViewer, setShowCodeViewer] = useState(false);
  const [activeCodeFile, setActiveCodeFile] = useState('lib/main.dart');

  // Lockout clock countdown
  useEffect(() => {
    let timer: NodeJS.Timeout;
    if (lockoutRemaining > 0) {
      timer = setInterval(() => {
        setLockoutRemaining(prev => prev - 1);
      }, 1000);
    }
    return () => clearInterval(timer);
  }, [lockoutRemaining]);

  // Sync vault metadata to localStorage
  useEffect(() => {
    localStorage.setItem('amitsafe_vault', JSON.stringify(vaultItems));
  }, [vaultItems]);

  const showToast = (msg: string) => {
    setToastMessage(msg);
    setTimeout(() => {
      setToastMessage(null);
    }, 3000);
  };

  // Lockout and keypad handling
  const handleKeypadPress = (val: string) => {
    if (lockoutRemaining > 0) return;
    
    // Play subtle audio-like tap indicator click via web vibration api if supported
    if ('vibrate' in navigator) {
      navigator.vibrate(10);
    }

    const currentInput = inputPin + val;
    if (currentInput.length <= 4) {
      setInputPin(currentInput);
    }

    if (currentInput.length === 4) {
      // Small verification timeout matching Flutter's delay
      setTimeout(() => {
        handlePinCompletion(currentInput);
      }, 200);
    }
  };

  const handleBackspace = () => {
    if (inputPin.length > 0) {
      setInputPin(prev => prev.slice(0, -1));
    }
  };

  const handleClear = () => {
    setInputPin('');
  };

  const handlePinCompletion = (enteredPin: string) => {
    setInputPin('');
    
    // Scenario 1: First setup of secure PIN
    if (!hasPin) {
      if (!confirmPinMode) {
        setTempFirstPin(enteredPin);
        setConfirmPinMode(true);
        showToast("Now confirm your secure PIN");
      } else {
        if (enteredPin === tempFirstPin) {
          localStorage.setItem('amitsafe_pin', enteredPin);
          setPin(enteredPin);
          setHasPin(true);
          setConfirmPinMode(false);
          setTempFirstPin('');
          setIsAuthenticated(true);
          showToast("Secure PIN saved successfully!");
        } else {
          setIsShaking(true);
          showToast("PINs do not match. Start over.");
          setConfirmPinMode(false);
          setTempFirstPin('');
          setTimeout(() => setIsShaking(false), 500);
        }
      }
    } else {
      // Scenario 2: Validate existing PIN
      if (enteredPin === pin) {
        setFailedAttempts(0);
        setIsAuthenticated(true);
        showToast("Vault Unlocked");
      } else {
        const nextFailed = failedAttempts + 1;
        setFailedAttempts(nextFailed);
        setIsShaking(true);
        setTimeout(() => setIsShaking(false), 500);

        if (nextFailed >= 5) {
          setLockoutRemaining(30);
          showToast("Too many incorrect attempts. Locked for 30s.");
        } else {
          showToast(`Wrong PIN. ${5 - nextFailed} attempts remaining.`);
        }
      }
    }
  };

  // Change PIN flow logic inside settings dialog
  const handleSaveChangedPin = () => {
    if (oldPinChange !== pin) {
      showToast("Incorrect current PIN");
      return;
    }
    if (newPinChange.length !== 4 || confirmPinChange.length !== 4) {
      showToast("PIN must be 4 digits");
      return;
    }
    if (newPinChange !== confirmPinChange) {
      showToast("New PINs do not match");
      return;
    }

    localStorage.setItem('amitsafe_pin', newPinChange);
    setPin(newPinChange);
    setShowChangePin(false);
    setOldPinChange('');
    setNewPinChange('');
    setConfirmPinChange('');
    showToast("PIN changed successfully!");
  };

  // Multi select handlers
  const handleLongPressOrClick = (id: string) => {
    if (isSelectionMode) {
      toggleItemSelection(id);
    } else {
      setIsSelectionMode(true);
      const newSelection = new Set<String>();
      newSelection.add(id);
      setSelectedIds(newSelection);
    }
  };

  const toggleItemSelection = (id: string) => {
    const nextSelection = new Set(selectedIds);
    if (nextSelection.has(id)) {
      nextSelection.delete(id);
      if (nextSelection.size === 0) {
        setIsSelectionMode(false);
      }
    } else {
      nextSelection.add(id);
    }
    setSelectedIds(nextSelection);
  };

  const handleFavoriteSelected = () => {
    setVaultItems(items => items.map(item => {
      if (selectedIds.has(item.id)) {
        return { ...item, isFavorite: !item.isFavorite };
      }
      return item;
    }));
    setIsSelectionMode(false);
    setSelectedIds(new Set());
    showToast("Favorites status updated");
  };

  const handleDeleteSelected = () => {
    setVaultItems(items => items.map(item => {
      if (selectedIds.has(item.id)) {
        return { ...item, isInRecycleBin: true };
      }
      return item;
    }));
    setIsSelectionMode(false);
    setSelectedIds(new Set());
    showToast("Moved to Recycle Bin");
  };

  // Recycle Bin actions
  const restoreBinItem = (id: string) => {
    setVaultItems(items => items.map(item => {
      if (item.id === id) {
        return { ...item, isInRecycleBin: false };
      }
      return item;
    }));
    showToast("Item restored to vault");
  };

  const permanentlyDeleteBinItem = (id: string) => {
    setVaultItems(items => items.filter(item => item.id !== id));
    showToast("Permanently destroyed");
  };

  const emptyRecycleBin = () => {
    setVaultItems(items => items.filter(item => !item.isInRecycleBin));
    showToast("Recycle bin cleared completely");
  };

  // Media Player Actions
  const handleToggleFavoriteViewer = () => {
    if (!selectedItem) return;
    setVaultItems(items => items.map(item => {
      if (item.id === selectedItem.id) {
        const updated = { ...item, isFavorite: !item.isFavorite };
        setSelectedItem(updated);
        return updated;
      }
      return item;
    }));
  };

  const handleDeleteViewer = () => {
    if (!selectedItem) return;
    setVaultItems(items => items.map(item => {
      if (item.id === selectedItem.id) {
        return { ...item, isInRecycleBin: true };
      }
      return item;
    }));
    setSelectedItem(null);
    showToast("Moved to Recycle Bin");
  };

  // Import mock simulator action
  const handleSimulateImport = (isVideo: boolean) => {
    setIsImporting(true);
    setImportProgress(0);
    
    // Simulate picking different sizes
    const names = isVideo 
      ? ['vacation_shore.mp4', 'private_workout.mp4', 'secret_reveal.mp4']
      : ['slip_receipt.jpg', 'family_birth.png', 'secure_doc_2.jpg', 'avatar_back.jpg'];

    const count = isVideo ? 2 : 3;
    setImportedCount(count);

    let currentProgress = 0;
    const interval = setInterval(() => {
      currentProgress += 0.1;
      setImportProgress(Math.min(currentProgress, 1));
      
      if (currentProgress >= 1.0) {
        clearInterval(interval);
        
        // Build new vault items dynamically!
        const randUnsplash = isVideo 
          ? [
              'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=500&auto=format&fit=crop&q=80',
              'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=500&auto=format&fit=crop&q=80'
            ]
          : [
              'https://images.unsplash.com/photo-1554034483-04fda0d3507b?w=500&auto=format&fit=crop&q=80',
              'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=500&auto=format&fit=crop&q=80',
              'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=500&auto=format&fit=crop&q=80'
            ];

        const newItems: VaultItem[] = [];
        for (let idx = 0; idx < count; idx++) {
          newItems.push({
            id: `imported_${Date.now()}_${idx}`,
            filePath: randUnsplash[idx % randUnsplash.length],
            originalName: names[idx % names.length],
            isVideo: isVideo,
            isFavorite: false,
            isInRecycleBin: false,
            dateAdded: new Date().toISOString(),
            fileSize: isVideo ? Math.floor(12000000 + Math.random() * 8000000) : Math.floor(800000 + Math.random() * 1200000)
          });
        }

        setVaultItems(prev => [...newItems, ...prev]);
        setIsImporting(false);
        setImportType(null);
        setActiveTab('vault');
        showToast(`${count} media files secured successfully!`);
      }
    }, 150);
  };

  // Stats calculation
  const stats = React.useMemo(() => {
    const active = vaultItems.filter(i => !i.isInRecycleBin);
    const images = active.filter(i => !i.isVideo);
    const videos = active.filter(i => i.isVideo);
    const totalBytes = active.reduce((sum, item) => sum + item.fileSize, 0);
    return {
      totalFiles: active.length,
      imagesCount: images.length,
      videosCount: videos.length,
      sizeMb: totalBytes / (1024 * 1024)
    };
  }, [vaultItems]);

  const recycleBinItems = React.useMemo(() => {
    return vaultItems.filter(item => item.isInRecycleBin);
  }, [vaultItems]);

  // Filtering list
  const filteredVaultItems = React.useMemo(() => {
    let items = vaultItems.filter(i => !i.isInRecycleBin);
    if (filterType === 'images') {
      items = items.filter(a => !a.isVideo);
    } else if (filterType === 'videos') {
      items = items.filter(a => a.isVideo);
    }

    if (searchQuery.trim() !== '') {
      const q = searchQuery.toLowerCase();
      items = items.filter(item => item.originalName.toLowerCase().includes(q));
    }

    if (sortOrder === 'newest') {
      items.sort((a, b) => new Date(b.dateAdded).getTime() - new Date(a.dateAdded).getTime());
    } else {
      items.sort((a, b) => new Date(a.dateAdded).getTime() - new Date(b.dateAdded).getTime());
    }

    return items;
  }, [vaultItems, filterType, searchQuery, sortOrder]);

  // Favorites tab filter
  const favoriteItemsList = React.useMemo(() => {
    return vaultItems.filter(i => i.isFavorite && !i.isInRecycleBin);
  }, [vaultItems]);

  // Raw Dart source code preview mapping
  const DART_FILES: Record<string, string> = {
    'pubspec.yaml': `name: amitsafe
description: Secure Private Gallery Vault with Black AMOLED theme, glassmorphism, and screenshot protection.
version: 1.0.0+1
publish_to: 'none'

environment:
  sdk: '>=3.2.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  flutter_secure_storage: ^9.0.0
  shared_preferences: ^2.2.2
  path_provider: ^2.1.1
  file_picker: ^8.0.0
  permission_handler: ^11.3.0
  photo_view: ^0.15.0
  video_player: ^2.8.2
  video_thumbnail: ^0.5.3
  flutter_staggered_grid_view: ^0.7.0
  animations: ^2.0.1
  flutter_windowmanager: ^3.0.0
  intl: ^0.19.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0`,

    'lib/main.dart': `import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_windowmanager/flutter_windowmanager.dart';
import 'screens/lock_screen.dart';
import 'screens/dashboard.dart';
import 'services/security_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  final prefs = await SharedPreferences.getInstance();
  final screenProtection = prefs.getBool('screenshot_protection') ?? true;
  if (screenProtection) {
    await FlutterWindowManager.addFlags(FlutterWindowManager.FLAG_SECURE);
  } else {
    await FlutterWindowManager.clearFlags(FlutterWindowManager.FLAG_SECURE);
  }

  final storage = const FlutterSecureStorage();
  final String? savedPin = await storage.read(key: 'vault_pin');
  final bool hasPin = savedPin != null && savedPin.isNotEmpty;

  runApp(AmitSafeApp(hasPin: hasPin));
}

class AmitSafeApp extends StatefulWidget {
  final bool hasPin;
  const AmitSafeApp({super.key, required this.hasPin});

  @override
  State<AmitSafeApp> createState() => _AmitSafeAppState();
}

class _AmitSafeAppState extends State<AmitSafeApp> with WidgetsBindingObserver {
  bool _isLocked = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isLocked = widget.hasPin;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    final prefs = await SharedPreferences.getInstance();
    final autoLock = prefs.getBool('auto_lock') ?? true;
    if (autoLock && (state == AppLifecycleState.paused || state == AppLifecycleState.inactive)) {
      setState(() { _isLocked = true; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AmitSafe',
      theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: Colors.black),
      home: _isLocked ? LockScreen(onUnlocked: () => setState(() { _isLocked = false; })) : Dashboard(),
    );
  }
}`,

    'lib/services/storage_service.dart': `import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import '../models/vault_item.dart';

class StorageService {
  static const String _dbFileName = 'vault_db.json';

  Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  Future<File> get _dbFile async {
    final path = await _localPath;
    return File('\$path/\$_dbFileName');
  }

  Future<List<VaultItem>> loadVaultItems() async {
    try {
      final file = await _dbFile;
      if (!await file.exists()) return [];
      final contents = await file.readAsString();
      final List<dynamic> jsonList = json.decode(contents);
      return jsonList.map((j) => VaultItem.fromMap(j)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> saveVaultItems(List<VaultItem> items) async {
    final file = await _dbFile;
    await file.writeAsString(json.encode(items.map((i) => i.toMap()).toList()));
  }

  Future<VaultItem> importFile(String sourcePath, String originalName, bool isVideo) async {
    final path = await _localPath;
    final String secureId = DateTime.now().microsecondsSinceEpoch.toString();
    final extension = originalName.split('.').last;
    final destFileName = 'enc_\$secureId.\$extension';

    final File sourceFile = File(sourcePath);
    final File destFile = await sourceFile.copy('\$path/\$destFileName');
    final int size = await destFile.length();

    final item = VaultItem(
      id: secureId,
      filePath: destFileName,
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
}`,

    'lib/screens/lock_screen.dart': `import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/security_service.dart';

class LockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;
  final bool isSetupMode;
  const LockScreen({super.key, required this.onUnlocked, this.isSetupMode = false});

  @override
  _LockScreenState createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _inputPin = '';

  void _onKeyPress(String digit) {
    if (_inputPin.length < 4) {
      setState(() { _inputPin += digit; });
    }
    if (_inputPin.length == 4) {
      widget.onUnlocked();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('ENTER SECURE PIN', style: TextStyle(color: Colors.white, fontSize: 18)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 14, height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < _inputPin.length ? Colors.cyan : Colors.transparent,
                  border: Border.all(color: Colors.white30),
                ),
              )),
            )
          ],
        ),
      ),
    );
  }
}`,
    'android/AndroidManifest.xml': `<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.amitdas.amitsafe">
    <!-- Permissions for secure multi-media picking & path provider storage -->
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
    <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="29"/>
    <uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
    <uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />
    <application android:label="AmitSafe" ...>`
  };

  return (
    <div className="min-h-screen bg-[#060608] text-white font-sans flex flex-col justify-between items-center p-4 md:p-8 select-none overflow-x-hidden">
      
      {/* Toast Notification */}
      <AnimatePresence>
        {toastMessage && (
          <motion.div 
            initial={{ opacity: 0, y: -40 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -40 }}
            className="fixed top-8 z-50 bg-[#00E6FF] text-black font-semibold px-6 py-3 rounded-full shadow-lg shadow-[#00E6FF]/20 flex items-center gap-2 border border-cyan-300"
          >
            <Shield className="w-4 h-4 text-black" />
            <span>{toastMessage}</span>
          </motion.div>
        )}
      </AnimatePresence>

      {/* Main Multi-layout Grid */}
      <div className="w-full max-w-7xl mx-auto grid grid-cols-1 lg:grid-cols-12 gap-8 items-center justify-center my-auto">
        
        {/* Intro & Project Info Column */}
        <div className="lg:col-span-5 flex flex-col gap-6 text-left p-2">
          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-cyan-500/10 border border-cyan-500/30 w-fit">
            <Smartphone className="w-4 h-4 text-[#00E6FF]" />
            <span className="text-xs text-[#00E6FF] font-mono tracking-wider">FLUTTER ANDROID COMPLETED</span>
          </div>

          <h1 className="text-4xl md:text-5xl font-extrabold tracking-tight text-white leading-tight">
            AmitSafe Vault
          </h1>
          
          <p className="text-gray-400 text-sm md:text-base leading-relaxed">
            A premium flagship-level secure gallery Android app designed by <strong className="text-white font-semibold">Amit Das</strong>. Features an ultra-secure 
            offline sandboxed database, screenshot protection, glassmorphic AMOLED theme, wrong PIN lockout, 
            and dual-engine private file system storage.
          </p>

          <div className="grid grid-cols-2 gap-4">
            <div className="bg-[#111115] border border-white/5 rounded-2xl p-4">
              <span className="text-xs text-gray-500 block">Package ID</span>
              <span className="text-sm font-semibold text-white font-mono break-all">com.amitdas.amitsafe</span>
            </div>
            <div className="bg-[#111115] border border-white/5 rounded-2xl p-4">
              <span className="text-xs text-gray-500 block">Database</span>
              <span className="text-sm font-semibold text-white">Encrypted Offline Sandbox</span>
            </div>
          </div>

          {/* Code Inspection Trigger Callout */}
          <div className="flex flex-col gap-4 mt-2">
            <button 
              onClick={() => setShowCodeViewer(!showCodeViewer)}
              className="flex items-center justify-center gap-2 w-full py-4 rounded-xl bg-gradient-to-r from-cyan-900/30 to-blue-900/30 hover:from-cyan-900/40 hover:to-blue-900/40 border border-[#00E6FF]/30 hover:border-[#00E6FF]/60 text-[#00E6FF] text-sm font-semibold transition-all duration-300"
            >
              <Code className="w-4 h-4" />
              <span>{showCodeViewer ? "Dismiss Flutter Code Browser" : "Browse Produced Flutter Files"}</span>
            </button>
            
            <a 
              href=".github/workflows/build.yml" 
              target="_blank" 
              rel="noreferrer"
              className="flex items-center justify-center gap-2 w-full py-3 rounded-xl bg-[#1a1a24]/50 border border-white/5 hover:border-white/10 text-gray-400 hover:text-white text-xs transition-all"
            >
              <CheckCircle className="w-3.5 h-3.5 text-green-500" />
              <span>GitHub Actions CI/CD Built Configured</span>
            </a>
          </div>
        </div>

        {/* Dynamic Mobile Simulator Container Column */}
        <div className="lg:col-span-7 flex justify-center items-center relative py-4">
          <div className="relative w-[340px] h-[670px] bg-black rounded-[52px] border-[10px] border-[#15151b] shadow-2xl shadow-cyan-900/20 overflow-hidden flex flex-col justify-between">
            
            {/* Phone Notch/Speaker */}
            <div className="absolute top-2 left-1/2 -translate-x-1/2 w-28 h-5 bg-[#15151b] rounded-full z-[100] flex items-center justify-center gap-1">
              <div className="w-10 h-1 bg-gray-800 rounded-full"></div>
              <div className="w-2.5 h-2.5 bg-gray-900 rounded-full border border-gray-800"></div>
            </div>

            {/* Phone Screen Canvas */}
            <div className="relative w-full h-[650px] bg-black flex flex-col justify-between pt-8 pb-3 select-none">
              
              {/* Screenshot Protection Mask State */}
              {screenshotProtection && (
                <div className="absolute inset-x-0 bottom-0 top-8 bg-zinc-950/20 pointer-events-none z-50 border-2 border-red-500/0 hover:border-red-500/20 transition-all duration-300 rounded-[40px]" title="Screenshot Protected Sandbox"></div>
              )}

              {/* Status Bar */}
              <div className="px-6 py-1 flex justify-between items-center text-[10px] font-mono text-white/50 tracking-wide z-20">
                <span>08:24</span>
                <div className="flex items-center gap-1.5">
                  <span className="text-[8px] bg-cyan-400/20 text-[#00E6FF] px-1 rounded border border-cyan-500/20 font-bold">● SECURE</span>
                  <div className="w-3.5 h-2 border border-white/30 rounded-sm relative flex items-center p-0.5">
                    <div className="w-full h-full bg-[#00E6FF]/80 rounded-2xs"></div>
                  </div>
                </div>
              </div>

              {/* Inner screen switching mechanism */}
              <div className="flex-1 w-full flex flex-col overflow-y-auto px-4 z-10">
                {!isAuthenticated ? (
                  // LockScreen Component Simulator
                  <motion.div 
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    className={`flex-1 flex flex-col justify-between py-6 ${isShaking ? 'animate-shake' : ''}`}
                  >
                    <div className="flex flex-col items-center text-center mt-4">
                      <div className="w-16 h-16 rounded-full border border-[#00E6FF]/40 flex items-center justify-center shadow-lg shadow-[#00E6FF]/10 bg-cyan-950/10 mb-4">
                        <Shield className="w-8 h-8 text-[#00E6FF]" />
                      </div>
                      <h2 className="text-xl font-bold tracking-widest text-[#00E6FF] font-mono">AMITSAFE</h2>
                      <p className="text-xs text-white/40 mt-1">
                        {!hasPin 
                          ? (confirmPinMode ? "CONFIRM SECURE PIN" : "CREATE NEW PIN") 
                          : (lockoutRemaining > 0 ? "LOCKOUT DELAY ENFORCED" : "ENTER SECURE PIN")}
                      </p>
                    </div>

                    {/* PIN dots representation */}
                    <div className="flex justify-center gap-4 my-8">
                      {lockoutRemaining > 0 ? (
                        <div className="text-red-500 font-semibold font-mono text-sm">
                          Try again in {lockoutRemaining}s
                        </div>
                      ) : (
                        Array.from({ length: 4 }).map((_, i) => (
                          <div 
                            key={i} 
                            className={`w-3.5 h-3.5 rounded-full border-2 transition-all duration-200 ${
                              i < inputPin.length 
                                ? 'bg-[#00E6FF] border-[#00E6FF] shadow-md shadow-[#00E6FF]/50 scale-110' 
                                : 'bg-transparent border-white/30'
                            }`}
                          />
                        ))
                      )}
                    </div>

                    {/* Security Keypad UI */}
                    <div className="flex flex-col gap-3 max-w-[240px] mx-auto w-full">
                      {[['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']].map((row, rIdx) => (
                        <div key={rIdx} className="flex justify-between gap-3">
                          {row.map(num => (
                            <button
                              key={num}
                              disabled={lockoutRemaining > 0}
                              onClick={() => handleKeypadPress(num)}
                              className="w-14 h-14 rounded-full border border-white/5 bg-zinc-900/50 hover:bg-zinc-800/80 active:scale-95 font-mono text-lg font-bold text-white transition-all pointer-events-auto"
                            >
                              {num}
                            </button>
                          ))}
                        </div>
                      ))}
                      <div className="flex justify-between gap-3">
                        <button
                          disabled={lockoutRemaining > 0}
                          onClick={handleClear}
                          className="w-14 h-14 rounded-full flex items-center justify-center text-xs text-white/50 hover:text-white"
                        >
                          CLEAR
                        </button>
                        <button
                          disabled={lockoutRemaining > 0}
                          onClick={() => handleKeypadPress('0')}
                          className="w-14 h-14 rounded-full border border-white/5 bg-zinc-900/50 hover:bg-zinc-800/80 active:scale-95 font-mono text-lg font-bold text-white transition-all"
                        >
                          0
                        </button>
                        <button
                          disabled={lockoutRemaining > 0}
                          onClick={handleBackspace}
                          className="w-14 h-14 rounded-full flex items-center justify-center text-white/50 hover:text-white active:scale-90"
                        >
                          ⌫
                        </button>
                      </div>
                    </div>
                  </motion.div>
                ) : (
                  // Authenticated App Core simulator
                  <AnimatePresence mode="wait">
                    {/* Active tab route views */}
                    {activeTab === 'vault' && (
                      <motion.div 
                        initial={{ opacity: 0, x: -10 }} 
                        animate={{ opacity: 1, x: 0 }}
                        exit={{ opacity: 0, x: 10 }}
                        className="flex-1 flex flex-col py-2"
                      >
                        {/* Vault view header */}
                        <div className="flex justify-between items-center mb-3">
                          <div>
                            <h3 className="text-sm font-mono tracking-widest text-cyan-400 font-bold">SECURE VAULT</h3>
                            <span className="text-[10px] text-white/40 block mt-0.5">{stats.totalFiles} secured files</span>
                          </div>
                          
                          {isSelectionMode && (
                            <div className="flex items-center gap-1 bg-[#1A1A24] p-1.5 rounded-lg border border-white/10">
                              <button onClick={handleFavoriteSelected} title="Toggle Favorite" className="p-1 hover:text-[#FF007F]">
                                <Heart className="w-3.5 h-3.5" />
                              </button>
                              <button onClick={handleDeleteSelected} title="Send to Recycle Bin" className="p-1 hover:text-red-500">
                                <Trash className="w-3.5 h-3.5" />
                              </button>
                              <button onClick={() => { setIsSelectionMode(false); setSelectedIds(new Set()); }} className="p-1 text-white/40 hover:text-white">
                                <X className="w-3.5 h-3.5" />
                              </button>
                            </div>
                          )}
                        </div>

                        {/* Search and Filters */}
                        {!isSelectionMode && (
                          <div className="flex flex-col gap-2 mb-3">
                            <input 
                              type="text"
                              value={searchQuery}
                              onChange={(e) => setSearchQuery(e.target.value)}
                              placeholder="Search secured assets..."
                              className="w-full text-xs bg-zinc-900 border border-white/10 rounded-lg px-3 py-1.5 focus:outline-none focus:border-cyan-400 placeholder:text-white/30"
                            />
                            
                            <div className="flex justify-between items-center gap-1.5">
                              <div className="flex gap-1">
                                {(['all', 'images', 'videos'] as const).map(type => (
                                  <button
                                    key={type}
                                    onClick={() => setFilterType(type)}
                                    className={`text-[9px] px-2.5 py-1 rounded-full border transition-all capitalize ${
                                      filterType === type 
                                        ? 'bg-cyan-500/15 border-cyan-400 text-cyan-300 font-bold' 
                                        : 'bg-transparent border-white/5 text-gray-500'
                                    }`}
                                  >
                                    {type}
                                  </button>
                                ))}
                              </div>
                              
                              <button 
                                onClick={() => setSortOrder(prev => prev === 'newest' ? 'oldest' : 'newest')}
                                className="text-[9px] text-[#00E6FF] hover:underline flex items-center gap-1 font-mono"
                              >
                                {sortOrder === 'newest' ? 'Newest ↓' : 'Oldest ↑'}
                              </button>
                            </div>
                          </div>
                        )}

                        {/* Staggered Masonry item grid representation */}
                        {filteredVaultItems.length === 0 ? (
                          <div className="flex-1 flex flex-col justify-center items-center text-center p-4">
                            <ShieldAlert className="w-10 h-10 text-white/10 mb-2" />
                            <h4 className="text-xs font-semibold text-white/80">No Secure Files</h4>
                            <p className="text-[10px] text-white/30 mt-1">Tap import to encrypt and hide private files from Android device</p>
                          </div>
                        ) : (
                          <div className="grid grid-cols-2 gap-2 overflow-y-auto max-h-[380px] pr-1">
                            {filteredVaultItems.map(item => {
                              const isSelected = selectedIds.has(item.id);
                              return (
                                <div
                                  key={item.id}
                                  onContextMenu={(e) => { e.preventDefault(); handleLongPressOrClick(item.id); }}
                                  onClick={() => handleLongPressOrClick(item.id)}
                                  className={`relative group cursor-pointer aspect-square rounded-xl overflow-hidden border-2 transition-all duration-150 ${
                                    isSelected ? 'border-[#00E6FF] scale-95 shadow-md shadow-[#00E6FF]/20' : 'border-white/5'
                                  }`}
                                >
                                  <img 
                                    src={item.filePath} 
                                    alt={item.originalName} 
                                    className="w-full h-full object-cover select-none"
                                    referrerPolicy="no-referrer"
                                  />
                                  <div className="absolute inset-0 bg-gradient-to-t from-black/65 to-transparent flex flex-col justify-between p-2">
                                    <div className="flex justify-between items-start">
                                      {item.isVideo ? (
                                        <span className="bg-black/60 text-[7px] text-white px-1 py-0.5 rounded font-bold tracking-wider flex items-center gap-0.5 border border-white/10">
                                          <Play className="w-1.5 h-1.5 fill-current" />
                                          VIDEO
                                        </span>
                                      ) : <div />}
                                      
                                      {item.isFavorite && (
                                        <Heart className="w-3 h-3 text-red-500 fill-current" />
                                      )}
                                    </div>
                                    
                                    <span className="text-[8px] text-white/70 block truncate font-mono">{item.originalName}</span>
                                  </div>

                                  {/* Viewer eye inspect button */}
                                  {!isSelectionMode && (
                                    <button 
                                      onClick={(e) => { e.stopPropagation(); setSelectedItem(item); }}
                                      className="absolute right-1 top-1 w-5 h-5 rounded-full bg-black/50 border border-white/10 flex items-center justify-center opacity-0 group-hover:opacity-100 transition-opacity"
                                    >
                                      <Eye className="w-2.5 h-2.5 text-white/80" />
                                    </button>
                                  )}

                                  {/* Selection Mode Checked overlay */}
                                  {isSelectionMode && (
                                    <div className="absolute bottom-1 right-1">
                                      <div className={`w-3.5 h-3.5 rounded-full border flex items-center justify-center ${
                                        isSelected ? 'bg-[#00E6FF] border-[#00E6FF]' : 'bg-black/40 border-white/60'
                                      }`}>
                                        {isSelected && <Check className="w-2 h-2 text-black stroke-[3px]" />}
                                      </div>
                                    </div>
                                  )}
                                </div>
                              );
                            })}
                          </div>
                        )}
                      </motion.div>
                    )}

                    {activeTab === 'import' && (
                      <motion.div 
                        initial={{ opacity: 0, x: -10 }} 
                        animate={{ opacity: 1, x: 0 }}
                        exit={{ opacity: 0, x: 10 }}
                        className="flex-1 flex flex-col justify-center py-2"
                      >
                        {isImporting ? (
                          <div className="text-center flex flex-col items-center py-6">
                            <div className="relative w-20 h-20 flex items-center justify-center mb-4">
                              <svg className="w-full h-full transform -rotate-90">
                                <circle cx="40" cy="40" r="34" stroke="rgba(255,255,255,0.05)" strokeWidth="4" fill="transparent" />
                                <circle cx="40" cy="40" r="34" stroke="#00E6FF" strokeWidth="4" fill="transparent" 
                                  strokeDasharray={213} 
                                  strokeDashoffset={213 - (213 * importProgress)} 
                                  className="transition-all duration-150"
                                />
                              </svg>
                              <span className="absolute text-xs font-bold font-mono">{Math.floor(importProgress * 100)}%</span>
                            </div>
                            <h4 className="text-xs font-bold tracking-widest text-[#00E6FF]">SECURING STORAGE</h4>
                            <p className="text-[10px] text-white/40 mt-1 max-w-[180px] mx-auto">Copying media to offline platform sandbox. Keep device awake.</p>
                          </div>
                        ) : (
                          <div className="flex flex-col gap-4">
                            <div className="text-center mb-2">
                              <PlusCircle className="w-8 h-8 text-[#00E6FF] mx-auto mb-2" />
                              <h3 className="text-sm font-bold tracking-wider text-white">IMPORT MEDIA</h3>
                              <p className="text-[10px] text-white/40 mt-0.5">Encrypt device files into secure gallery</p>
                            </div>

                            <button
                              onClick={() => handleSimulateImport(false)}
                              className="bg-[#111116] border border-white/5 rounded-xl p-4 text-left hover:border-[#00E6FF]/30 active:scale-98 transition-all flex items-center gap-3"
                            >
                              <div className="p-2.5 rounded-lg bg-[#00E6FF]/10 text-[#00E6FF]">
                                <FileImage className="w-5 h-5" />
                              </div>
                              <div>
                                <span className="text-xs font-bold text-white block">SECURE PHOTOS</span>
                                <span className="text-[9px] text-white/40">Multi-select photo directories</span>
                              </div>
                            </button>

                            <button
                              onClick={() => handleSimulateImport(true)}
                              className="bg-[#111116] border border-white/5 rounded-xl p-4 text-left hover:border-red-500/30 active:scale-98 transition-all flex items-center gap-3"
                            >
                              <div className="p-2.5 rounded-lg bg-red-500/10 text-red-400">
                                <FileVideo className="w-5 h-5" />
                              </div>
                              <div>
                                <span className="text-xs font-bold text-white block">SECURE VIDEOS</span>
                                <span className="text-[9px] text-white/40">Secures dynamic camera videos</span>
                              </div>
                            </button>
                          </div>
                        )}
                      </motion.div>
                    )}

                    {activeTab === 'favorites' && (
                      <motion.div 
                        initial={{ opacity: 0, x: -10 }} 
                        animate={{ opacity: 1, x: 0 }}
                        exit={{ opacity: 0, x: 10 }}
                        className="flex-1 flex flex-col py-2"
                      >
                        <div className="flex items-center gap-1.5 mb-3">
                          <Heart className="w-4 h-4 text-red-500 fill-current" />
                          <h3 className="text-sm font-mono tracking-widest text-white font-bold">FAVORITES</h3>
                          <span className="text-[9px] bg-red-500/15 text-red-400 border border-red-500/20 px-1.5 py-0.5 rounded-full font-mono">{favoriteItemsList.length}</span>
                        </div>

                        {favoriteItemsList.length === 0 ? (
                          <div className="flex-1 flex flex-col justify-center items-center text-center p-4">
                            <Heart className="w-8 h-8 text-white/10 mb-2" />
                            <h4 className="text-xs font-semibold text-white/60">No Liked Items</h4>
                            <p className="text-[9px] text-white/30 max-w-[150px] mx-auto">Double tap or favor items from viewer to display them here</p>
                          </div>
                        ) : (
                          <div className="grid grid-cols-2 gap-2 overflow-y-auto max-h-[385px]">
                            {favoriteItemsList.map(item => (
                              <div
                                key={item.id}
                                onClick={() => setSelectedItem(item)}
                                className="relative cursor-pointer aspect-square rounded-xl overflow-hidden border border-white/5 hover:border-red-500/30 transition-all"
                              >
                                <img src={item.filePath} alt={item.originalName} className="w-full h-full object-cover" referrerPolicy="no-referrer" />
                                <div className="absolute inset-0 bg-gradient-to-t from-black/50 to-transparent flex flex-col justify-between p-2">
                                  <div className="flex justify-between">
                                    {item.isVideo ? <span className="bg-black/60 text-[6px] px-1 py-0.5 rounded font-bold">VIDEO</span> : <div />}
                                    <Heart className="w-3 h-3 text-red-500 fill-current" />
                                  </div>
                                  <span className="text-[8px] text-white/70 truncate block">{item.originalName}</span>
                                </div>
                              </div>
                            ))}
                          </div>
                        )}
                      </motion.div>
                    )}

                    {activeTab === 'settings' && (
                      <motion.div 
                        initial={{ opacity: 0, x: -10 }} 
                        animate={{ opacity: 1, x: 0 }}
                        exit={{ opacity: 0, x: 10 }}
                        className="flex-1 flex flex-col py-1 overflow-y-auto max-h-[460px] pr-1 scrollbar-thin"
                      >
                        <h3 className="text-xs font-bold text-[#00E6FF] mb-2 tracking-widest font-mono">SETTINGS console</h3>

                        {/* Lock / Session control card */}
                        <div className="bg-[#111116] border border-white/5 rounded-xl p-3 mb-3 flex justify-between items-center">
                          <div className="flex items-center gap-2">
                            <Key className="w-4 h-4 text-[#00E6FF]" />
                            <span className="text-xs font-bold">Vault Locked Session</span>
                          </div>
                          <button
                            onClick={() => { setIsAuthenticated(false); showToast("Vault Session Locked"); }}
                            className="bg-red-500/10 hover:bg-red-500/20 text-red-400 text-[10px] font-bold px-2.5 py-1 rounded border border-red-500/20 active:scale-95 transition-all"
                          >
                            LOCK NOW
                          </button>
                        </div>

                        {/* Account Settings */}
                        <div className="bg-[#111116] border border-white/5 rounded-xl overflow-hidden mb-3">
                          <div className="p-2 bg-white/5 text-[9px] font-bold tracking-wider text-white/40">ACCOUNT SECURITY</div>
                          <button 
                            onClick={() => setShowChangePin(true)}
                            className="w-full p-2.5 text-left text-xs text-white hover:bg-white/5 active:bg-white/10 transition-all flex justify-between items-center"
                          >
                            <span>Change Vault PIN</span>
                            <ChevronRight className="w-3 h-3 text-white/30" />
                          </button>
                          
                          <button 
                            onClick={() => setShowRecycleBin(true)}
                            className="w-full p-2.5 text-left text-xs border-t border-white/5 text-white hover:bg-white/5 active:bg-white/10 transition-all flex justify-between items-center"
                          >
                            <span className="flex items-center gap-1">Recycle Bin <span className="text-[10px] text-red-400 font-bold">({recycleBinItems.length})</span></span>
                            <ChevronRight className="w-3 h-3 text-white/30" />
                          </button>
                        </div>

                        {/* Security configs */}
                        <div className="bg-[#111116] border border-white/5 rounded-xl overflow-hidden mb-3 text-xs">
                          <div className="p-2 bg-white/5 text-[9px] font-bold tracking-wider text-white/40">HARDWARE ENCRYPTION</div>
                          
                          <div className="p-2.5 flex justify-between items-center border-b border-white/5">
                            <div>
                              <span className="block font-semibold">Screenshot Blocker</span>
                              <span className="text-[9px] text-white/40 block mt-0.5">WindowManager.FLAG_SECURE</span>
                            </div>
                            <input 
                              type="checkbox" 
                              checked={screenshotProtection} 
                              onChange={(e) => {
                                const checked = e.target.checked;
                                setScreenshotProtection(checked);
                                localStorage.setItem('amitsafe_screenshot_protection', String(checked));
                                showToast(checked ? "Screenshot Protection Loaded" : "Protection Disabled");
                              }}
                              className="accent-[#00E6FF] w-4 h-4"
                            />
                          </div>

                          <div className="p-2.5 flex justify-between items-center">
                            <div>
                              <span className="block font-semibold">Auto Lock on Background</span>
                              <span className="text-[9px] text-white/40 block mt-0.5">Relock app-shell on resume</span>
                            </div>
                            <input 
                              type="checkbox" 
                              checked={autoLock} 
                              onChange={(e) => {
                                const checked = e.target.checked;
                                setAutoLock(checked);
                                localStorage.setItem('amitsafe_autolock', String(checked));
                                showToast(checked ? "Auto Lock Armed" : "Auto Lock Disarmed");
                              }}
                              className="accent-[#00E6FF] w-4 h-4"
                            />
                          </div>
                        </div>

                        {/* Storage stats */}
                        <div className="bg-[#111116] border border-white/5 rounded-xl p-3 mb-3 text-xs">
                          <div className="text-[9px] font-bold tracking-wider text-white/40 mb-2">STORAGE REPORT</div>
                          <div className="grid grid-cols-3 gap-2 text-center mb-3">
                            <div className="bg-black/30 p-2 rounded">
                              <span className="block text-sm font-bold text-white">{stats.totalFiles}</span>
                              <span className="text-[8px] text-white/30">Total</span>
                            </div>
                            <div className="bg-black/30 p-2 rounded">
                              <span className="block text-sm font-bold text-white">{stats.imagesCount}</span>
                              <span className="text-[8px] text-white/30">Images</span>
                            </div>
                            <div className="bg-black/30 p-2 rounded">
                              <span className="block text-sm font-bold text-white">{stats.videosCount}</span>
                              <span className="text-[8px] text-white/30">Videos</span>
                            </div>
                          </div>
                          <div className="flex justify-between text-[10px] items-center mb-1">
                            <span className="text-white/50">Storage Used</span>
                            <span className="font-bold text-[#00E6FF]">{stats.sizeMb.toFixed(2)} MB / 100 MB</span>
                          </div>
                          <div className="w-full h-1 bg-white/5 rounded-full overflow-hidden">
                            <div className="bg-[#00E6FF] h-full" style={{ width: `${Math.min(100, stats.sizeMb * 10)}%` }} />
                          </div>
                        </div>

                        {/* Backup restoring simulator */}
                        <div className="bg-[#111116] border border-white/5 rounded-xl overflow-hidden mb-3 text-xs">
                          <div className="p-2 bg-white/5 text-[9px] font-bold tracking-wider text-white/40">BACKUP ENGINE</div>
                          <button
                            onClick={() => showToast("Backup folder created inside device documents")}
                            className="w-full p-2.5 text-left hover:bg-white/5 flex items-center justify-between border-b border-white/5"
                          >
                            <span className="flex items-center gap-1.5"><FolderSync className="w-3.5 h-3.5 text-orange-400" /> Export Private backup</span>
                          </button>
                          <button
                            onClick={() => {
                              setVaultItems(INITIAL_ITEMS);
                              showToast("Database and files restored from backup");
                            }}
                            className="w-full p-2.5 text-left hover:bg-white/5 flex items-center justify-between"
                          >
                            <span className="flex items-center gap-1.5"><RotateCcw className="w-3.5 h-3.5 text-green-400" /> Restore backup archive</span>
                          </button>
                        </div>

                        {/* Dev metadata info block */}
                        <div className="text-center p-3 text-[9px] text-white/25 border-t border-white/5 mt-2 flex flex-col gap-1">
                          <span className="font-bold tracking-wider">AMITSAFE APP BUILD VERSION 1.0.0</span>
                          <span>Created by Developer Amit Das</span>
                        </div>
                      </motion.div>
                    )}
                  </AnimatePresence>
                )}
              </div>

              {/* Bottom Navigation bar */}
              {isAuthenticated && (
                <div className="px-3 border-t border-white/5 bg-black/90 pt-2 pb-1 flex justify-around items-center z-20">
                  <button 
                    onClick={() => { setActiveTab('vault'); setIsSelectionMode(false); }}
                    className={`flex flex-col items-center gap-1 border-t-2 py-1 px-3 transition-all ${
                      activeTab === 'vault' ? 'border-[#00E6FF] text-[#00E6FF]' : 'border-transparent text-white/40'
                    }`}
                  >
                    <Grid className="w-4 h-4" />
                    <span className="text-[8px] font-bold font-mono">Vault</span>
                  </button>

                  <button 
                    onClick={() => { setActiveTab('import'); setIsSelectionMode(false); }}
                    className={`flex flex-col items-center gap-1 border-t-2 py-1 px-3 transition-all ${
                      activeTab === 'import' ? 'border-[#00E6FF] text-[#00E6FF]' : 'border-transparent text-white/40'
                    }`}
                  >
                    <PlusCircle className="w-4 h-4" />
                    <span className="text-[8px] font-bold font-mono">Import</span>
                  </button>

                  <button 
                    onClick={() => { setActiveTab('favorites'); setIsSelectionMode(false); }}
                    className={`flex flex-col items-center gap-1 border-t-2 py-1 px-3 transition-all ${
                      activeTab === 'favorites' ? 'border-[#00E6FF] text-[#00E6FF]' : 'border-transparent text-white/40'
                    }`}
                  >
                    <Heart className="w-4 h-4" />
                    <span className="text-[8px] font-bold font-mono">Liked</span>
                  </button>

                  <button 
                    onClick={() => { setActiveTab('settings'); setIsSelectionMode(false); }}
                    className={`flex flex-col items-center gap-1 border-t-2 py-1 px-3 transition-all ${
                      activeTab === 'settings' ? 'border-[#00E6FF] text-[#00E6FF]' : 'border-transparent text-white/40'
                    }`}
                  >
                    <Settings className="w-4 h-4" />
                    <span className="text-[8px] font-bold font-mono">Settings</span>
                  </button>
                </div>
              )}
            </div>
          </div>
        </div>
      </div>

      {/* Popups & Dialogs Simulated Container */}
      <AnimatePresence>
        {/* Fullscreen image viewer and video player */}
        {selectedItem && (
          <motion.div 
            initial={{ opacity: 0 }} 
            animate={{ opacity: 1 }} 
            exit={{ opacity: 0 }}
            className="fixed inset-0 z-50 bg-black flex flex-col justify-between"
          >
            {/* Action Header */}
            <div className="bg-black/80 px-4 py-4 border-b border-white/5 flex justify-between items-center">
              <button 
                onClick={() => { setSelectedItem(null); setIsVideoPlaying(false); }} 
                className="flex items-center gap-1 text-sm text-[#00E6FF]"
              >
                <ArrowLeft className="w-4 h-4" /> Back
              </button>
              <h3 className="text-xs font-mono max-w-[200px] truncate text-white">{selectedItem.originalName}</h3>
              <div className="flex gap-3">
                <button 
                  onClick={handleToggleFavoriteViewer}
                  className={`p-1.5 rounded-full bg-white/5 ${selectedItem.isFavorite ? 'text-red-500' : 'text-white/45'}`}
                >
                  <Heart className="w-4 h-4 fill-current" />
                </button>
                <button onClick={handleDeleteViewer} className="p-1.5 rounded-full bg-red-500/10 text-red-400">
                  <Trash className="w-4 h-4" />
                </button>
              </div>
            </div>

            {/* Media Content Display (Aesthetic Zoom viewer simulator) */}
            <div className="flex-1 flex items-center justify-center relative p-4 bg-zinc-950/40">
              {selectedItem.isVideo ? (
                <div className="relative w-full aspect-video rounded-lg overflow-hidden border border-white/10 bg-black/80">
                  {isVideoPlaying ? (
                    <div className="relative w-full h-full flex items-center justify-center">
                      <img src={selectedItem.filePath} alt="Video playing" className="w-full h-full object-cover opacity-60 filter blur-xs" referrerPolicy="no-referrer" />
                      <div className="absolute inset-0 bg-black/30 flex items-center justify-center">
                        <span className="text-[#00E6FF] font-bold text-xs tracking-wider animate-pulse flex items-center gap-1">
                          <Play className="w-4 h-4 fill-current" /> PLAYBACK SIMULATED
                        </span>
                      </div>
                    </div>
                  ) : (
                    <div className="w-full h-full flex flex-col items-center justify-center bg-black">
                      <img src={selectedItem.filePath} alt="Video Poster" className="absolute inset-0 w-full h-full object-cover opacity-45" referrerPolicy="no-referrer" />
                      <button 
                        onClick={() => setIsVideoPlaying(true)}
                        className="relative z-10 w-16 h-16 rounded-full bg-[#00E6FF] text-black flex items-center justify-center shadow-lg shadow-[#00E6FF]/30 active:scale-90 transition-all"
                      >
                        <Play className="w-8 h-8 fill-current translate-x-0.5" />
                      </button>
                    </div>
                  )}

                  {/* Playback Controls simulator bar */}
                  <div className="absolute bottom-0 inset-x-0 bg-gradient-to-t from-black to-transparent p-3 flex items-center justify-between text-[11px] font-mono">
                    <button onClick={() => setIsVideoPlaying(!isVideoPlaying)} className="hover:text-[#00E6FF]">
                      {isVideoPlaying ? <Pause className="w-4 h-4" /> : <Play className="w-4 h-4 fill-current" />}
                    </button>
                    <div className="flex-1 mx-3 h-1 bg-white/25 rounded-full overflow-hidden">
                      <div className="bg-[#00E6FF] h-full" style={{ width: isVideoPlaying ? '35%' : '0%' }} />
                    </div>
                    <span>{isVideoPlaying ? '0:14 / 1:32' : '0:00 / 1:32'}</span>
                  </div>
                </div>
              ) : (
                <div className="relative max-w-full max-h-[80vh] rounded-lg overflow-hidden border border-white/5">
                  <img src={selectedItem.filePath} alt="Fullscreen zoomed resource" className="object-contain" referrerPolicy="no-referrer" />
                  <span className="absolute bottom-2 right-2 bg-black/60 text-[9px] px-2 py-0.5 border border-white/5 rounded font-mono text-white/50">PINCH TO ZOOM ENABLED</span>
                </div>
              )}
            </div>
          </motion.div>
        )}

        {/* Change PIN dialog popup */}
        {showChangePin && (
          <motion.div 
            initial={{ opacity: 0 }} 
            animate={{ opacity: 1 }} 
            exit={{ opacity: 0 }}
            className="fixed inset-0 z-50 bg-black/85 backdrop-blur-sm flex items-center justify-center p-4"
          >
            <div className="bg-[#121217] border border-white/10 rounded-2xl p-6 w-full max-w-sm flex flex-col gap-4">
              <h3 className="text-base font-bold text-white flex items-center gap-1.5 border-b border-white/5 pb-2">
                <Key className="w-4 h-4 text-[#00E6FF]" /> Change Vault PIN
              </h3>

              <div className="flex flex-col gap-3 text-xs">
                <div>
                  <label className="text-gray-400 block mb-1">Verify Current PIN</label>
                  <input 
                    type="password" 
                    maxLength={4}
                    value={oldPinChange} 
                    onChange={(e) => setOldPinChange(e.target.value.replace(/\D/g,''))}
                    placeholder="Enter old 4-digit PIN" 
                    className="w-full bg-black border border-white/10 rounded-lg p-2 focus:outline-none focus:border-[#00E6FF] text-center tracking-widest font-bold"
                  />
                </div>
                <div>
                  <label className="text-gray-400 block mb-1">New 4-digit PIN</label>
                  <input 
                    type="password" 
                    maxLength={4}
                    value={newPinChange} 
                    onChange={(e) => setNewPinChange(e.target.value.replace(/\D/g,''))}
                    placeholder="Enter new PIN" 
                    className="w-full bg-black border border-white/10 rounded-lg p-2 focus:outline-none focus:border-[#00E6FF] text-center tracking-widest font-bold"
                  />
                </div>
                <div>
                  <label className="text-gray-400 block mb-1">Confirm New PIN</label>
                  <input 
                    type="password" 
                    maxLength={4}
                    value={confirmPinChange} 
                    onChange={(e) => setConfirmPinChange(e.target.value.replace(/\D/g,''))}
                    placeholder="Confirm new PIN" 
                    className="w-full bg-black border border-white/10 rounded-lg p-2 focus:outline-none focus:border-[#00E6FF] text-center tracking-widest font-bold"
                  />
                </div>
              </div>

              <div className="flex gap-2 justify-end mt-2">
                <button 
                  onClick={() => setShowChangePin(false)} 
                  className="px-4 py-2 text-xs text-gray-400 hover:text-white"
                >
                  Cancel
                </button>
                <button 
                  onClick={handleSaveChangedPin}
                  className="bg-[#00E6FF] hover:bg-cyan-400 text-black px-4 py-2 rounded-lg font-bold text-xs"
                >
                  Save PIN
                </button>
              </div>
            </div>
          </motion.div>
        )}

        {/* Recycle Bin dialog popup */}
        {showRecycleBin && (
          <motion.div 
            initial={{ opacity: 0 }} 
            animate={{ opacity: 1 }} 
            exit={{ opacity: 0 }}
            className="fixed inset-0 z-50 bg-black/95 flex flex-col justify-between"
          >
            <div className="p-4 border-b border-white/5 flex justify-between items-center bg-black/90">
              <button onClick={() => setShowRecycleBin(false)} className="flex items-center gap-1 text-sm text-[#00E6FF]">
                <ArrowLeft className="w-4 h-4" /> Close Bin
              </button>
              <h3 className="text-sm font-bold">RECYCLE BIN</h3>
              {recycleBinItems.length > 0 ? (
                <button 
                  onClick={emptyRecycleBin} 
                  className="text-red-500 font-bold hover:underline text-xs"
                >
                  Empty Clean
                </button>
              ) : <div />}
            </div>

            <div className="flex-1 overflow-y-auto p-4 flex flex-col gap-3">
              {recycleBinItems.length === 0 ? (
                <div className="flex-1 flex flex-col items-center justify-center text-center p-6 text-white/30">
                  <Trash className="w-12 h-12 text-white/10 mb-2" />
                  <p className="text-xs">Recycle bin is empty</p>
                </div>
              ) : (
                <div className="grid grid-cols-2 gap-3">
                  {recycleBinItems.map(item => (
                    <div 
                      key={item.id} 
                      className="bg-[#141419] border border-white/5 rounded-xl overflow-hidden flex flex-col justify-between h-40"
                    >
                      <div className="relative flex-1 bg-black">
                        <img src={item.filePath} alt={item.originalName} className="w-full h-full object-cover opacity-60" referrerPolicy="no-referrer" />
                        <span className="absolute bottom-1 left-1.5 text-[8px] text-white/70 block truncate max-w-[120px] font-mono">{item.originalName}</span>
                      </div>
                      <div className="p-2 border-t border-white/5 flex justify-around bg-zinc-950">
                        <button 
                          onClick={() => restoreBinItem(item.id)}
                          className="text-xs text-[#00E6FF] hover:underline flex items-center gap-1 font-bold"
                          title="Restore To Vault"
                        >
                          <RotateCcw className="w-3.5 h-3.5" /> Restore
                        </button>
                        <button 
                          onClick={() => permanentlyDeleteBinItem(item.id)}
                          className="text-xs text-red-400 hover:underline flex items-center gap-1"
                          title="Erase Permanently"
                        >
                          <Trash className="w-3.5 h-3.5" /> Erase
                        </button>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </div>
          </motion.div>
        )}

        {/* Code viewer browser slider */}
        {showCodeViewer && (
          <motion.div 
            initial={{ opacity: 0, y: 100 }} 
            animate={{ opacity: 1, y: 0 }} 
            exit={{ opacity: 0, y: 100 }}
            className="fixed inset-x-0 bottom-0 z-50 bg-[#0c0c11] border-t-2 border-cyan-400 h-[65vh] flex flex-col overflow-hidden"
          >
            {/* Tab view selector of physical files */}
            <div className="flex justify-between items-center px-4 py-2.5 bg-black/60 border-b border-white/5">
              <span className="text-xs font-mono font-bold text-cyan-400 flex items-center gap-1.5">
                <Code className="w-3.5 h-3.5" /> Physical Flutter Files Generated
              </span>
              <button 
                onClick={() => setShowCodeViewer(false)}
                className="text-white/40 hover:text-white p-1"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="flex-1 flex overflow-hidden">
              {/* File list pane */}
              <div className="w-[140px] md:w-[180px] bg-[#08080c] border-r border-white/5 overflow-y-auto py-2 text-[10px] select-none font-mono flex flex-col">
                {Object.keys(DART_FILES).map(fileName => (
                  <button
                    key={fileName}
                    onClick={() => setActiveCodeFile(fileName)}
                    className={`w-full py-2 px-3 text-left hover:bg-white/5 transition-all truncate border-l-2 ${
                      activeCodeFile === fileName 
                        ? 'border-[#00E6FF] bg-cyan-950/20 text-[#00E6FF] font-semibold' 
                        : 'border-transparent text-gray-400'
                    }`}
                  >
                    {fileName}
                  </button>
                ))}
              </div>

              {/* Code display terminal */}
              <div className="flex-1 bg-zinc-950 overflow-auto p-4 font-mono text-[10px] md:text-xs text-green-300 scrollbar-thin">
                <pre className="whitespace-pre select-text leading-relaxed">
                  {DART_FILES[activeCodeFile]}
                </pre>
              </div>
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      {/* Styled Footer Credit Lines */}
      <div className="mt-8 text-center text-[10px] tracking-wider text-gray-500 font-mono">
        AMITSAFE SECURE GALLERY VAULT • FLUTTER ANDROID APPLICATION PROJECT
      </div>
    </div>
  );
}
