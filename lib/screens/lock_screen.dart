import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/security_service.dart';

class LockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;
  final bool isSetupMode;

  const LockScreen({
    super.key,
    required this.onUnlocked,
    this.isSetupMode = false,
  });

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  final _securityService = SecurityService();
  String _inputPin = '';
  String _setupFirstPin = '';
  bool _confirmMode = false;
  bool _isShaking = false;
  bool _isLockedOut = false;
  int _lockoutTimeSec = 0;
  Timer? _lockoutTimer;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0.0, end: 24.0)
        .chain(CurveTween(curve: Curves.elasticIn))
        .animate(_shakeController);

    _checkLockout();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _lockoutTimer?.cancel();
    super.dispose();
  }

  void _checkLockout() async {
    final locked = await _securityService.isLockedOut();
    if (locked) {
      final seconds = await _securityService.getRemainingLockoutSeconds();
      setState(() {
        _isLockedOut = true;
        _lockoutTimeSec = seconds;
      });
      _startLockoutCountdown();
    } else {
      setState(() {
        _isLockedOut = false;
        _lockoutTimeSec = 0;
      });
    }
  }

  void _startLockoutCountdown() {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      final seconds = await _securityService.getRemainingLockoutSeconds();
      if (seconds <= 0) {
        timer.cancel();
        setState(() {
          _isLockedOut = false;
          _lockoutTimeSec = 0;
        });
        await _securityService.resetFailedAttempts();
      } else {
        setState(() {
          _lockoutTimeSec = seconds;
        });
      }
    });
  }

  void _onKeyPress(String val) {
    if (_isLockedOut) return;
    HapticFeedback.lightImpact();

    if (_inputPin.length < 4) {
      setState(() {
        _inputPin += val;
      });
    }

    if (_inputPin.length == 4) {
      // Process PIN entry
      Future.delayed(const Duration(milliseconds: 200), () {
        _handlePinCompletion();
      });
    }
  }

  void _onBackspace() {
    if (_inputPin.isNotEmpty) {
      HapticFeedback.lightImpact();
      setState(() {
        _inputPin = _inputPin.substring(0, _inputPin.length - 1);
      });
    }
  }

  void _onClear() {
    if (_inputPin.isNotEmpty) {
      HapticFeedback.mediumImpact();
      setState(() {
        _inputPin = '';
      });
    }
  }

  void _handlePinCompletion() async {
    if (widget.isSetupMode || !await _securityService.hasPin()) {
      // Create/Setup PIN flows
      if (!_confirmMode) {
        // Step 1: Save first entered PIN
        setState(() {
          _setupFirstPin = _inputPin;
          _inputPin = '';
          _confirmMode = true;
        });
      } else {
        // Step 2: Confirm entered PIN matches matches first PIN
        if (_inputPin == _setupFirstPin) {
          // Success! Save secure PIN
          await _securityService.savePin(_inputPin);
          await _securityService.resetFailedAttempts();
          widget.onUnlocked();
        } else {
          // No match, trigger shake and reset
          _triggerShake();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PINs do not match. Start over.'),
              backgroundColor: Colors.red,
            ),
          );
          setState(() {
            _confirmMode = false;
            _setupFirstPin = '';
            _inputPin = '';
          });
        }
      }
    } else {
      // Direct login verify
      final success = await _securityService.verifyPin(_inputPin);
      if (success) {
        await _securityService.resetFailedAttempts();
        widget.onUnlocked();
      } else {
        _triggerShake();
        final attempts = await _securityService.incrementFailedAttempts();
        if (attempts >= 5) {
          _checkLockout();
        }
        setState(() {
          _inputPin = '';
        });
      }
    }
  }

  void _triggerShake() {
    HapticFeedback.heavyImpact();
    setState(() {
      _isShaking = true;
    });
    _shakeController.forward().then((_) {
      _shakeController.reverse();
      setState(() {
        _isShaking = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    String headingText = 'ENTER SECURE PIN';
    if (widget.isSetupMode) {
      headingText = _confirmMode ? 'CONFIRM YOUR PIN' : 'CREATE NEW PIN';
    } else if (_isLockedOut) {
      headingText = 'LOCKED OUT';
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Header section
              Column(
                children: [
                  const SizedBox(height: 24),
                  Container(
                    height: 80,
                    width: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.15),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        Icons.shield_outlined,
                        size: 40,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'AMITSAFE',
                    style: TextStyle(
                      fontFamily: 'Space Grotesk',
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 6,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    headingText,
                    style: TextStyle(
                      fontSize: 14,
                      letterSpacing: 2,
                      color: Colors.white.withOpacity(0.6),
                    ),
                  ),
                ],
              ),

              // PIN Indicator dots
              AnimatedBuilder(
                animation: _shakeAnimation,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(_isShaking ? _shakeAnimation.value * (1.0 - _shakeController.value * 2.0).clamp(-1.0, 1.0) : 0, 0),
                    child: child,
                  );
                },
                child: _isLockedOut
                    ? Text(
                        'Retry in $_lockoutTimeSec seconds',
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(4, (index) {
                          bool isActive = index < _inputPin.length;
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isActive
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.transparent,
                              border: Border.all(
                                color: isActive
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.white.withOpacity(0.3),
                                width: 2,
                              ),
                              boxShadow: isActive
                                  ? [
                                      BoxShadow(
                                        color: Theme.of(context).colorScheme.primary.withOpacity(0.8),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                      )
                                    ]
                                  : [],
                            ),
                          );
                        }),
                      ),
              ),

              // Pad / Keyboard UI
              Opacity(
                opacity: _isLockedOut ? 0.3 : 1.0,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [_keypadButton('1'), _keypadButton('2'), _keypadButton('3')],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [_keypadButton('4'), _keypadButton('5'), _keypadButton('6')],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [_keypadButton('7'), _keypadButton('8'), _keypadButton('9')],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _iconKeypadButton(Icons.clear, _onClear),
                        _keypadButton('0'),
                        _iconKeypadButton(Icons.backspace_outlined, _onBackspace),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _keypadButton(String digit) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isLockedOut ? null : () => _onKeyPress(digit),
        borderRadius: BorderRadius.circular(40),
        splashColor: Theme.of(context).colorScheme.primary.withOpacity(0.15),
        highlightColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withOpacity(0.04),
              width: 1.5,
            ),
            color: const Color(0xFF1E1E1E).withOpacity(0.4),
          ),
          child: Center(
            child: Text(
              digit,
              style: const TextStyle(
                fontFamily: 'Space Grotesk',
                fontSize: 26,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _iconKeypadButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isLockedOut ? null : onTap,
        borderRadius: BorderRadius.circular(40),
        splashColor: Colors.white.withOpacity(0.1),
        highlightColor: Colors.white.withOpacity(0.05),
        child: Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 24,
            color: Colors.white.withOpacity(0.7),
          ),
        ),
      ),
    );
  }
}
