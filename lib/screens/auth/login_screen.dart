import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/responsive.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    // Başarılıysa AuthGate ekranı kendisi değiştirir.
    await context.read<AuthProvider>().login(
      _email.text.trim(),
      _password.text,
    );
  }

  Future<void> _resetPassword() async {
    final emailError = Validators.email(_email.text);
    if (emailError != null) {
      showMessage(context, 'Önce e-posta adresinizi yazın');
      return;
    }
    final email = _email.text.trim();
    final sent = await context.read<AuthProvider>().resetPassword(email);
    if (sent && mounted) {
      showMessage(context, 'Hesap varsa sıfırlama bağlantısı gönderildi');
    }
  }

  void _openRegister() {
    context.read<AuthProvider>().clearError();
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    return Scaffold(
      body: Form(
        key: _formKey,
        child: FormBody(
          alignment: Alignment.center,
          children: [
            Icon(
              Icons.luggage_outlined,
              size: 64,
              color: theme.colorScheme.primary,
            ),
            Text(
              'Splitway',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Text(
              'Geziyi birlikte planlayın, masrafı adil bölüşün.',
              textAlign: TextAlign.center,
            ),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'E-posta'),
              validator: Validators.email,
            ),
            TextFormField(
              controller: _password,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              decoration: const InputDecoration(labelText: 'Şifre'),
              validator: Validators.required,
              onFieldSubmitted: (_) => _login(),
            ),
            if (auth.error != null)
              Text(
                auth.error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            LoadingButton(
              label: 'Giriş yap',
              isLoading: auth.isLoading,
              onPressed: _login,
            ),
            TextButton(
              onPressed: auth.isLoading ? null : _resetPassword,
              child: const Text('Şifremi unuttum'),
            ),
            OutlinedButton(
              onPressed: auth.isLoading ? null : _openRegister,
              child: const Text('Hesap oluştur'),
            ),
          ],
        ),
      ),
    );
  }
}
