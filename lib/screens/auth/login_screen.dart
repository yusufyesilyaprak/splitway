import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/landmarks.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/password_field.dart';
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
    return AnnotatedRegion(
      // Koyu gökyüzünün üstünde saat ve pil simgeleri beyaz olsun.
      value: AppTheme.systemBars,
      child: Scaffold(
        body: Form(
          key: _formKey,
          child: FormBody(
            banner: const _WelcomeBanner(),
            children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'E-posta'),
                validator: Validators.email,
              ),
              PasswordField(
                controller: _password,
                autofillHints: const [AutofillHints.password],
                validator: Validators.required,
                onSubmitted: _login,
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
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.paddingOf(context).top + 270,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const SkyScene(Landmark.eiffel, sunset: true),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Splitway',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'Geziyi birlikte planlayın,\nmasrafı adil bölüşün.',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
