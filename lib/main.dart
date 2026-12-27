import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'core/constants.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/group_provider.dart';
import 'screens/auth/auth_gate.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/reminder_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (useEmulators) {
    await FirebaseAuth.instance.useAuthEmulator(localHost, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(localHost, 8080);
  }

  final authService = AuthService();
  final apiService = ApiService(
    baseUrl: apiBaseUrl,
    getToken: authService.getIdToken,
  );
  unawaited(apiService.wakeUp());
  runApp(
    SplitwayApp(
      authService: authService,
      firestoreService: FirestoreService(),
      apiService: apiService,
      reminderService: ReminderService(),
    ),
  );
}

/// Servisler dışarıdan verilir, böylece testlerde sahteleri kullanılabilir.
class SplitwayApp extends StatelessWidget {
  const SplitwayApp({
    super.key,
    required this.authService,
    required this.firestoreService,
    required this.apiService,
    required this.reminderService,
  });

  final AuthService authService;
  final FirestoreService firestoreService;
  final ApiService apiService;
  final ReminderService reminderService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: firestoreService),
        Provider.value(value: apiService),
        Provider.value(value: reminderService),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService, firestoreService),
        ),
        // Oturum değişince grupları yeni kullanıcı için dinler. E-postası
        // doğrulanmamış kullanıcıya kurallar izin vermediği için beklenir.
        ChangeNotifierProxyProvider<AuthProvider, GroupProvider>(
          create: (_) => GroupProvider(firestoreService, reminderService),
          update: (_, auth, groups) =>
              groups!..setUser(auth.isEmailVerified ? auth.uid : ''),
        ),
      ],
      child: MaterialApp(
        title: 'Splitway',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const AuthGate(),
      ),
    );
  }
}
