import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/group.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/api_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/responsive.dart';
import '../profile/profile_screen.dart';
import 'group_detail_screen.dart';

/// Kullanıcının üye olduğu grupların listesi.
class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  void _createGroup(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final firestore = context.read<FirestoreService>();
    showDialog<void>(
      context: context,
      builder: (_) => TextPromptDialog(
        title: 'Grup oluştur',
        label: 'Grup adı',
        action: 'Oluştur',
        validator: Validators.name,
        onSubmit: (name) =>
            firestore.createGroup(name, auth.uid, auth.userName),
      ),
    );
  }

  void _joinGroup(BuildContext context) {
    final api = context.read<ApiService>();
    showDialog<void>(
      context: context,
      builder: (_) => TextPromptDialog(
        title: 'Kodla katıl',
        label: 'Davet kodu',
        action: 'Katıl',
        capitalization: TextCapitalization.characters,
        validator: Validators.inviteCode,
        onSubmit: (code) async {
          final name = await api.joinGroup(code.toUpperCase());
          if (context.mounted) showMessage(context, '$name grubuna katıldınız');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GroupProvider>();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('Gruplarım'),
        actions: [
          IconButton(
            tooltip: 'Kodla katıl',
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => _joinGroup(context),
          ),
          IconButton(
            tooltip: 'Profil',
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createGroup(context),
        icon: const Icon(Icons.add),
        label: const Text('Grup oluştur'),
      ),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(GroupProvider provider) {
    if (provider.error != null) {
      return ErrorView(message: provider.error!, onRetry: provider.retry);
    }
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.groups.isEmpty) {
      return const EmptyState(
        icon: Icons.groups_outlined,
        title: 'Henüz grubunuz yok',
        message:
            'Yeni bir grup oluşturun veya arkadaşınızın davet koduyla katılın.',
      );
    }
    return ResponsiveList(
      itemCount: provider.groups.length,
      itemBuilder: (_, i) => _GroupCard(group: provider.groups[i]),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final Group group;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(group.name, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(
          group.memberIds.map(group.nameOf).join(', '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => GroupDetailScreen(groupId: group.id),
          ),
        ),
      ),
    );
  }
}
