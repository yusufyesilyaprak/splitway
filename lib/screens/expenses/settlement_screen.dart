import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/exceptions.dart';
import '../../models/group.dart';
import '../../models/settlement.dart';
import '../../services/api_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/formatters.dart';
import '../../utils/settlement_calculator.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/responsive.dart';

/// Kimin kime ne kadar ödeyeceğini gösterir.
class SettlementScreen extends StatefulWidget {
  const SettlementScreen({super.key, required this.group});

  final Group group;

  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends State<SettlementScreen> {
  late Future<Settlement> _settlement = _load();
  bool _isLocal = false;

  /// Hesabı sunucudan ister, sunucu kapalıysa aynı algoritmayı cihazda çalıştırır.
  Future<Settlement> _load() async {
    final firestore = context.read<FirestoreService>();
    _isLocal = false;
    try {
      return await context.read<ApiService>().getSettlement(widget.group.id);
    } on ApiException catch (e) {
      if (!e.isServerDown) rethrow;
      final expenses = await firestore.getExpenses(widget.group.id);
      _isLocal = true;
      return calculateSettlement(widget.group.memberIds, expenses);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hesaplaşma')),
      body: FutureBuilder<Settlement>(
        future: _settlement,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: '${snapshot.error}',
              onRetry: () => setState(() => _settlement = _load()),
            );
          }
          final settlement = snapshot.data!;
          if (settlement.transfers.isEmpty) {
            return const EmptyState(
              icon: Icons.handshake_outlined,
              title: 'Hesaplar denk',
              message: 'Kimsenin kimseye borcu yok.',
            );
          }
          return ResponsiveList(
            header: _buildSummary(settlement),
            itemCount: settlement.transfers.length,
            itemBuilder: (_, i) => _buildTransfer(settlement.transfers[i]),
          );
        },
      ),
    );
  }

  Widget _buildSummary(Settlement settlement) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Kişi başı ${formatMoney(settlement.perPerson)}',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      Text('Toplam ${formatMoney(settlement.total)}'),
      if (_isLocal)
        const Text('Sunucuya ulaşılamadı, hesap bu cihazda yapıldı.'),
    ],
  );

  Widget _buildTransfer(Transfer transfer) {
    final group = widget.group;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${group.nameOf(transfer.from)} → ${group.nameOf(transfer.to)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatMoney(transfer.amount),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}
