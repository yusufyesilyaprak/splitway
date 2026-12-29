import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/avatar.dart';
import '../../widgets/avatar_picker.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/landmarks.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/responsive.dart';
import '../../widgets/scene_app_bar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: context.read<AuthProvider>().userName,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateName(_name.text.trim());
    if (mounted) showMessage(context, ok ? 'İsim güncellendi' : auth.error!);
  }

  Future<void> _changeAvatar(Avatar current) async {
    final auth = context.read<AuthProvider>();
    final avatar = await pickAvatar(context, current);
    if (avatar == null) return;
    final ok = await auth.updateAvatar(avatar.name);
    if (mounted) showMessage(context, ok ? 'Avatar güncellendi' : auth.error!);
  }

  Future<void> _logout() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.logout();
    if (!mounted) return;
    ok ? Navigator.pop(context) : showMessage(context, auth.error!);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final avatar = Avatar.byName(auth.avatar) ?? Avatar.of(auth.uid);
    return Scaffold(
      appBar: SceneAppBar(
        title: 'Profil',
        landmark: Landmark.pisa,
        child: Text(auth.currentUser?.email ?? ''),
      ),
      body: Form(
        key: _formKey,
        child: FormBody(
          children: [
            Center(
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: auth.isLoading ? null : () => _changeAvatar(avatar),
                child: AvatarView(avatar, size: 128),
              ),
            ),
            Center(
              child: TextButton.icon(
                onPressed: auth.isLoading ? null : () => _changeAvatar(avatar),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Avatarı değiştir'),
              ),
            ),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'İsim'),
              validator: Validators.name,
            ),
            LoadingButton(
              label: 'Kaydet',
              isLoading: auth.isLoading,
              onPressed: _save,
            ),
            TextButton.icon(
              onPressed: auth.isLoading ? null : _logout,
              icon: const Icon(Icons.logout),
              label: const Text('Çıkış yap'),
            ),
          ],
        ),
      ),
    );
  }
}
