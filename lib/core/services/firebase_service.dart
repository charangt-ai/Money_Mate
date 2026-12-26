import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Handles Firebase initialization and tracks whether Firebase is configured.
class FirebaseService {
  FirebaseService._();

  static bool _initialized = false;
  static String? _initError;

  static bool get isInitialized => _initialized;
  static String? get initError => _initError;

  /// Initializes Firebase using [DefaultFirebaseOptions.currentPlatform].
  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      _initError = null;
    } catch (error) {
      _initialized = false;
      _initError = error.toString();
      if (kDebugMode) {
        debugPrint('Firebase initialization skipped or failed: $error');
      }
    }
  }
}
