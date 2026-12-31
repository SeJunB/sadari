import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

const _appId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
Future<FirebaseAppCheck>? _initializing;

Future<FirebaseAppCheck> _initialize() async {
  final app = await Firebase.initializeApp(
    options: const FirebaseOptions(
      appId: _appId,
      apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
      messagingSenderId: String.fromEnvironment('FIREBASE_PROJECT_NUMBER'),
      projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
    ),
  );
  final check = FirebaseAppCheck.instanceFor(app: app);
  await check.activate(providerAndroid: const AndroidPlayIntegrityProvider());
  return check;
}

/// The local API and owner-only development web app don't need attestation.
Future<Map<String, String>> gameCreationHeaders() async {
  final headers = {'Content-Type': 'application/json; charset=utf-8'};
  if (kIsWeb ||
      defaultTargetPlatform != TargetPlatform.android ||
      _appId.isEmpty) {
    return headers;
  }

  try {
    final check = await (_initializing ??= _initialize());
    final token = await check.getToken().timeout(const Duration(seconds: 15));
    if (token == null || token.isEmpty) {
      throw StateError('App verification failed');
    }
    headers['X-Firebase-AppCheck'] = token;
    return headers;
  } catch (_) {
    _initializing = null;
    rethrow;
  }
}
