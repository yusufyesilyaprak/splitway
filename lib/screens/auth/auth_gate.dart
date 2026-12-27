import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../groups/groups_screen.dart';
import 'login_screen.dart';
import 'verify_email_screen.dart';

/// Oturum yoksa giriş, e-posta doğrulanmadıysa doğrulama, ikisi de tamamsa
/// gruplar ekranını gösterir.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isReady) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (auth.currentUser == null) return const LoginScreen();
    if (!auth.isEmailVerified) return const VerifyEmailScreen();
    return const GroupsScreen();
  }
}
