import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../groups/groups_screen.dart';
import 'login_screen.dart';

/// Oturum açıksa grupları, değilse giriş ekranını gösterir.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isReady) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.currentUser == null
        ? const LoginScreen()
        : const GroupsScreen();
  }
}
