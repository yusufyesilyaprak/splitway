import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/responsive.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final ok = await context.read<AuthProvider>().register(
      _name.text.trim(),
      _email.text.trim(),
      _password.text,
    );
    // Alttaki AuthGate artık grupları gösteriyor, bu ekranı kapatmak yeterli.
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Hesap oluştur')),
      body: Form(
        key: _formKey,
        child: FormBody(
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'İsim'),
              validator: Validators.name,
            ),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'E-posta'),
              validator: Validators.email,
            ),
            TextFormField(
              controller: _password,
              obscureText: true,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Şifre',
                helperText: 'En az 8 karakter',
              ),
              validator: Validators.password,
            ),
            TextFormField(
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Şifre tekrar'),
              validator: (value) =>
                  value == _password.text ? null : 'Şifreler aynı değil',
              onFieldSubmitted: (_) => _register(),
            ),
            if (auth.error != null)
              Text(
                auth.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            LoadingButton(
              label: 'Hesap oluştur',
              isLoading: auth.isLoading,
              onPressed: _register,
            ),
          ],
        ),
      ),
    );
  }
}
