import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecurityService {
  final _storage = const FlutterSecureStorage();
  static const String _pinKey = 'vault_pin';
  static const String _failedAttemptsKey = 'failed_attempts';
  static const String _lockoutTimeKey = 'lockout_time_epoch';

  // Securely savings/getting PIN
  Future<bool> hasPin() async {
    final pin = await _storage.read(key: _pinKey);
    return pin != null && pin.isNotEmpty;
  }

  Future<void> savePin(String pin) async {
    await _storage.write(key: _pinKey, value: pin);
  }

  Future<bool> verifyPin(String enteredPin) async {
    final savedPin = await _storage.read(key: _pinKey);
    return savedPin == enteredPin;
  }

  Future<void> changePin(String oldPin, String newPin) async {
    final verified = await verifyPin(oldPin);
    if (verified) {
      await savePin(newPin);
    } else {
      throw Exception('Incorrect current PIN entered');
    }
  }

  // Handle lockout due to failure limit
  Future<bool> isLockedOut() async {
    final prefs = await SharedPreferences.getInstance();
    final lockoutEpoch = prefs.getInt(_lockoutTimeKey) ?? 0;
    if (lockoutEpoch == 0) return false;

    final remaining = lockoutEpoch - DateTime.now().millisecondsSinceEpoch;
    if (remaining <= 0) {
      // Lockout duration expired
      await prefs.remove(_lockoutTimeKey);
      await prefs.setInt(_failedAttemptsKey, 0);
      return false;
    }
    return true;
  }

  Future<int> getRemainingLockoutSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    final lockoutEpoch = prefs.getInt(_lockoutTimeKey) ?? 0;
    if (lockoutEpoch == 0) return 0;

    final remainingMs = lockoutEpoch - DateTime.now().millisecondsSinceEpoch;
    final sec = (remainingMs / 1000).round();
    return sec > 0 ? sec : 0;
  }

  Future<int> incrementFailedAttempts() async {
    final prefs = await SharedPreferences.getInstance();
    final currentAttempts = (prefs.getInt(_failedAttemptsKey) ?? 0) + 1;
    await prefs.setInt(_failedAttemptsKey, currentAttempts);

    if (currentAttempts >= 5) {
      // 5 failed attempts -> lock for 30 seconds
      final nextUnlock = DateTime.now().add(const Duration(seconds: 30)).millisecondsSinceEpoch;
      await prefs.setInt(_lockoutTimeKey, nextUnlock);
    }
    return currentAttempts;
  }

  Future<void> resetFailedAttempts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_failedAttemptsKey, 0);
    await prefs.remove(_lockoutTimeKey);
  }

  Future<int> getFailedAttempts() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_failedAttemptsKey) ?? 0;
  }
}
