import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/group.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/dialogs.dart';

/// Üye listesi. Grup sahibi buradan üye çıkarabilir.
class MembersScreen extends StatelessWidget {
  const MembersScreen({super.key, required this.groupId});

  final String groupId;

  Future<void> _remove(BuildContext context, Group group, String uid) async {
    final api = context.read<ApiService>();
    final name = group.nameOf(uid);
    final confirmed = await confirmDelete(
      context,
      title: '$name çıkarılsın mı?',
      message: 'Gruba tekrar girmesi için davet kodunu kullanması gerekir.',
      action: 'Çıkar',
    );
    if (!confirmed || !context.mounted) return;
    await runWithMessage(
      context,
      () => api.removeMember(group.id, uid),
      success: '$name gruptan çıkarıldı',
    );
  }

  @override
  Widget build(BuildContext context) {
    final group = context.watch<GroupProvider>().byId(groupId);
    final isOwner = group?.isOwner(context.watch<AuthProvider>().uid) ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('Üyeler')),
      body: ListView(
        children: [
          if (group != null)
            for (final uid in group.memberIds)
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(group.nameOf(uid)),
                subtitle: group.isOwner(uid) ? const Text('Grup sahibi') : null,
                trailing: isOwner && !group.isOwner(uid)
                    ? TextButton(
                        onPressed: () => _remove(context, group, uid),
                        child: const Text('Çıkar'),
                      )
                    : null,
              ),
        ],
      ),
    );
  }
}
