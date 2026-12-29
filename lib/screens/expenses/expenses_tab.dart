import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../models/expense.dart';
import '../../models/group.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/reminder_service.dart';
import '../../utils/formatters.dart';
import '../../utils/settlement_calculator.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/expense_tile.dart';
import '../../widgets/landmarks.dart';
import '../../widgets/pop_in.dart';
import '../../widgets/responsive.dart';
import 'expense_form_screen.dart';
import 'settlement_screen.dart';

/// Harcama listesi ve toplam.
class ExpensesTab extends StatefulWidget {
  const ExpensesTab({super.key, required this.group});

  final Group group;

  @override
  State<ExpensesTab> createState() => _ExpensesTabState();
}

class _ExpensesTabState extends State<ExpensesTab> {
  late final FirestoreService _firestore = context.read();
  late Stream<List<Expense>> _expenses = _watch();

  /// Son gelen harcamalar, ilk yüklemeden önce null.
  Set<String>? _knownIds;

  /// Ekran açıkken eklenen ve henüz animasyonu bitmemiş harcamalar.
  final _newIds = <String>{};

  /// Harcamaları dinler. Her değişiklikte borç hatırlatması da güncellenir.
  Stream<List<Expense>> _watch() {
    final reminders = context.read<ReminderService>();
    final uid = context.read<AuthProvider>().uid;
    return _firestore.watchExpenses(widget.group.id).map((expenses) {
      final settlement = calculateSettlement(widget.group.memberIds, expenses);
      unawaited(reminders.update(widget.group, uid, settlement));
      final ids = {for (final expense in expenses) expense.id};
      _newIds.addAll(ids.difference(_knownIds ?? ids));
      _knownIds = ids;
      return expenses;
    });
  }

  Future<void> _openForm([Expense? expense]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ExpenseFormScreen(group: widget.group, expense: expense),
      ),
    );
    if (saved == true && mounted) showMessage(context, 'Harcama kaydedildi');
  }

  Future<void> _delete(Expense expense) async {
    final confirmed = await confirmDelete(
      context,
      title: 'Harcama silinsin mi?',
      message: '"${expense.title}" kalıcı olarak silinecek.',
    );
    if (!confirmed || !mounted) return;
    await runWithMessage(
      context,
      () => _firestore.deleteExpense(widget.group.id, expense.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'expenses',
        onPressed: _openForm,
        icon: const Icon(Icons.add),
        label: const Text('Harcama ekle'),
      ),
      body: StreamBuilder<List<Expense>>(
        stream: _expenses,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(
              message: '${snapshot.error}',
              onRetry: () => setState(() => _expenses = _watch()),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final expenses = snapshot.data!;
          if (expenses.isEmpty) {
            return const EmptyState(
              landmark: Landmark.galata,
              icon: Icons.receipt_long_outlined,
              title: 'Henüz harcama yok',
              message:
                  'Ödemeleri ekledikçe kimin kime borcu olduğu hesaplanır.',
            );
          }
          return ResponsiveList(
            header: _TotalCard(group: widget.group, expenses: expenses),
            itemCount: expenses.length,
            itemBuilder: (_, i) => _buildItem(expenses[i]),
          );
        },
      ),
    );
  }

  Widget _buildItem(Expense expense) {
    // Aynı kural firestore.rules içinde de var, burada sadece menüyü gizliyoruz.
    final uid = context.read<AuthProvider>().uid;
    final canEdit = expense.createdBy == uid || widget.group.isOwner(uid);
    return PopIn(
      key: ValueKey(expense.id),
      enabled: _newIds.contains(expense.id),
      onEnd: () => _newIds.remove(expense.id),
      child: ExpenseTile(
        expense: expense,
        group: widget.group,
        onEdit: canEdit ? () => _openForm(expense) : null,
        onDelete: canEdit ? () => _delete(expense) : null,
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.group, required this.expenses});

  final Group group;
  final List<Expense> expenses;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = expenses.fold(0.0, (sum, e) => sum + e.amountTry);
    return Card(
      child: Stack(
        children: [
          Positioned.fill(child: SkyScene(Landmark.of(group.id))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Toplam harcama',
                        style: TextStyle(color: Colors.white),
                      ),
                      // Büyük tutarlar taşmasın diye yazı sığacak kadar küçülür.
                      FittedBox(
                        child: Text(
                          formatMoney(total),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    foregroundColor: AppTheme.navy,
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => SettlementScreen(group: group),
                    ),
                  ),
                  child: const Text('Hesaplaş'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
