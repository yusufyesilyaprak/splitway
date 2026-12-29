import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/landmarks.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/responsive.dart';
import '../../widgets/scene_app_bar.dart';

/// E-postadaki bağlantı açılana kadar gösterilen ekran.
class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({super.key});

  Future<void> _check(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final verified = await auth.checkEmailVerified();
    // Doğrulandıysa AuthGate ekranı kendisi değiştirir.
    if (verified || !context.mounted) return;
    showMessage(context, auth.error ?? 'E-posta henüz doğrulanmamış');
  }

  Future<void> _resend(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final sent = await auth.sendVerificationEmail();
    if (!context.mounted) return;
    showMessage(context, sent ? 'Doğrulama e-postası gönderildi' : auth.error!);
  }

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.logout();
    if (!ok && context.mounted) showMessage(context, auth.error!);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: SceneAppBar(
        title: 'E-postanızı doğrulayın',
        landmark: Landmark.galata,
        child: Text(auth.currentUser?.email ?? ''),
      ),
      body: FormBody(
        children: [
          Icon(
            Icons.mark_email_unread_outlined,
            size: 72,
            color: Theme.of(context).colorScheme.primary,
          ),
          const Text(
            'E-posta adresinize gelen bağlantıyı açın, sonra buraya dönüp '
            'devam edin. E-posta gelmediyse spam klasörüne bakın veya '
            'yeniden gönderin.',
            textAlign: TextAlign.center,
          ),
          LoadingButton(
            label: 'Doğruladım, devam et',
            isLoading: auth.isLoading,
            onPressed: () => _check(context),
          ),
          OutlinedButton(
            onPressed: auth.isLoading ? null : () => _resend(context),
            child: const Text('Yeniden gönder'),
          ),
          TextButton.icon(
            onPressed: auth.isLoading ? null : () => _logout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Çıkış yap'),
          ),
        ],
      ),
    );
  }
}
