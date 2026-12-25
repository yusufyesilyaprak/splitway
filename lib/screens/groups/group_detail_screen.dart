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
import '../expenses/expenses_tab.dart';
import '../places/places_tab.dart';
import 'members_screen.dart';

/// Grubun içi: gidilecek yerler ve harcamalar sekmeleri.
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
      message:
          '"${group.name}" bütün yerleri ve harcamalarıyla kalıcı olarak silinecek.',
    );
    if (!confirmed || !context.mounted) return;
    final ok = await runWithMessage(context, () => api.deleteGroup(group.id));
    if (ok && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final group = context.watch<GroupProvider>().byId(groupId);
    if (group == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.group_off_outlined,
          title: 'Bu gruba erişilemiyor',
          message: 'Grup silinmiş veya gruptan çıkarılmış olabilirsiniz.',
        ),
      );
    }
    final isOwner = group.isOwner(context.watch<AuthProvider>().uid);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(group.name),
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
                ],
              ],
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Gidilecekler'),
              Tab(text: 'Harcamalar'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            PlacesTab(groupId: groupId),
            ExpensesTab(group: group),
          ],
        ),
      ),
    );
  }
}
