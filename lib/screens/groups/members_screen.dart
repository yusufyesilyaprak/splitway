import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/group.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/landmarks.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/responsive.dart';
import '../../widgets/scene_app_bar.dart';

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
      appBar: SceneAppBar(
        title: 'Üyeler',
        landmark: Landmark.of(groupId),
        child: Text(group?.name ?? ''),
      ),
      body: LandmarkBackground(
        child: ResponsiveList(
          itemCount: group?.memberIds.length ?? 0,
          itemBuilder: (_, i) =>
              _buildMember(context, group!, group.memberIds[i], isOwner),
        ),
      ),
    );
  }

  Widget _buildMember(
    BuildContext context,
    Group group,
    String uid,
    bool isOwner,
  ) => Card(
    child: ListTile(
      leading: MemberAvatar(group: group, uid: uid),
      title: Text(group.nameOf(uid)),
      subtitle: group.isOwner(uid) ? const Text('Grup sahibi') : null,
      trailing: isOwner && !group.isOwner(uid)
          ? TextButton(
              onPressed: () => _remove(context, group, uid),
              child: const Text('Çıkar'),
            )
          : null,
    ),
  );
}
