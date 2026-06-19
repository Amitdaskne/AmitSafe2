import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_windowmanager/flutter_windowmanager.dart';
import 'screens/lock_screen.dart';
import 'screens/dashboard.dart';
import 'services/security_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  // Check screenshot protection setting and apply
  final prefs = await SharedPreferences.getInstance();
  final screenProtection = prefs.getBool('screenshot_protection') ?? true;
  if (screenProtection) {
    await FlutterWindowManager.addFlags(FlutterWindowManager.FLAG_SECURE);
  } else {
    await FlutterWindowManager.clearFlags(FlutterWindowManager.FLAG_SECURE);
  }

  // Initialize security storage and check PIN existence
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
  final _securityService = SecurityService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isLocked = widget.hasPin; // Start locked if pin exists
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    // Auto lock App on Background / Resume
    final prefs = await SharedPreferences.getInstance();
    final autoLock = prefs.getBool('auto_lock') ?? true;
    
    if (autoLock) {
      if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
        setState(() {
          _isLocked = true;
        });
      }
    }
  }

  void _onUnlocked() {
    setState(() {
      _isLocked = false;
    });
  }

  void _onLocked() {
    setState(() {
      _isLocked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AmitSafe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E6FF), // Neon Cyan accent
          secondary: Color(0xFFFF007F), // Neon Pink accent
          surface: Color(0xFF121212),
          background: Colors.black,
          onPrimary: Colors.black,
          onSecondary: Colors.white,
          onBackground: Colors.white,
          onSurface: Colors.white,
        ),
        fontFamily: 'Inter',
        cardTheme: CardTheme(
          color: const Color(0xFF1E1E1E).withOpacity(0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: Colors.white.withOpacity(0.08),
              width: 1,
            ),
          ),
        ),
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: _isLocked
            ? LockScreen(
                onUnlocked: _onUnlocked,
                isSetupMode: !widget.hasPin,
              )
            : Dashboard(onLockRequested: _onLocked),
      ),
    );
  }
}
