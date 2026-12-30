import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/group.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/api_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/landmarks.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/scene_app_bar.dart';
import '../expenses/expense_list.dart';
import 'members_screen.dart';

/// Grubun içi: üyeler, davet kodu ve harcamalar.
///
/// Grubun kendisi değil id'si alınır, güncel hali [GroupProvider]'dan okunur.
/// Böylece ad veya üyeler değişince ekran kendiliğinden yenilenir.
class GroupDetailScreen extends StatelessWidget {
  const GroupDetailScreen({super.key, required this.groupId});

  final String groupId;

  Future<void> _copyCode(BuildContext context, Group group) async {
    await Clipboard.setData(ClipboardData(text: group.inviteCode));
    if (context.mounted) {
      showMessage(context, 'Davet kodu kopyalandı: ${group.inviteCode}');
    }
  }

  void _rename(BuildContext context, Group group) {
    final firestore = context.read<FirestoreService>();
    showDialog<void>(
      context: context,
      builder: (_) => TextPromptDialog(
        title: 'Grup adını değiştir',
        label: 'Grup adı',
        action: 'Kaydet',
        initialValue: group.name,
        validator: Validators.name,
        onSubmit: (name) => firestore.renameGroup(group.id, name),
      ),
    );
  }

  Future<void> _delete(BuildContext context, Group group) async {
    final api = context.read<ApiService>();
    final confirmed = await confirmDelete(
      context,
      title: 'Grup silinsin mi?',
      message: '"${group.name}" bütün harcamalarıyla kalıcı olarak silinecek.',
    );
    if (!confirmed || !context.mounted) return;
    final ok = await runWithMessage(context, () => api.deleteGroup(group.id));
    if (ok && context.mounted) Navigator.pop(context);
  }

  Future<void> _leave(BuildContext context, Group group) async {
    final api = context.read<ApiService>();
    final uid = context.read<AuthProvider>().uid;
    final confirmed = await confirmDelete(
      context,
      title: 'Gruptan çıkılsın mı?',
      message:
          '"${group.name}" listenizden kalkar. Davet koduyla tekrar katılabilirsiniz.',
      action: 'Çık',
    );
    if (!confirmed || !context.mounted) return;
    final ok = await runWithMessage(
      context,
      () => api.removeMember(group.id, uid),
    );
    if (ok && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final group = context.watch<GroupProvider>().byId(groupId);
    if (group == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          landmark: Landmark.eiffel,
          icon: Icons.group_off_outlined,
          title: 'Bu gruba erişilemiyor',
          message: 'Grup silinmiş veya gruptan çıkarılmış olabilirsiniz.',
        ),
      );
    }
    final isOwner = group.isOwner(context.watch<AuthProvider>().uid);

    return Scaffold(
      appBar: SceneAppBar(
        title: group.name,
        landmark: Landmark.of(group.id),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () => _copyCode(context, group),
            icon: const Icon(Icons.copy, size: 18),
            label: Text(group.inviteCode),
          ),
          PopupMenuButton<VoidCallback>(
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => MembersScreen(groupId: groupId),
                  ),
                ),
                child: const Text('Üyeler'),
              ),
              if (isOwner) ...[
                PopupMenuItem(
                  value: () => _rename(context, group),
                  child: const Text('Adını değiştir'),
                ),
                PopupMenuItem(
                  value: () => _delete(context, group),
                  child: const Text('Grubu sil'),
                ),
              ] else
                PopupMenuItem(
                  value: () => _leave(context, group),
                  child: const Text('Gruptan çık'),
                ),
            ],
          ),
        ],
        child: AvatarStack(group: group),
      ),
      body: LandmarkBackground(
        // Kendi messenger'ı sayesinde mesajlar "ekle" butonunun üstüne
        // binmez, butonu yukarı iter.
        child: ScaffoldMessenger(child: ExpenseList(group: group)),
      ),
    );
  }
}
