import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/expense.dart';
import '../../models/group.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/expense_tile.dart';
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
  late Stream<List<Expense>> _expenses = _firestore.watchExpenses(
    widget.group.id,
  );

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
              onRetry: () => setState(
                () => _expenses = _firestore.watchExpenses(widget.group.id),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final expenses = snapshot.data!;
          if (expenses.isEmpty) {
            return const EmptyState(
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
    return ExpenseTile(
      expense: expense,
      payerName: widget.group.nameOf(expense.paidBy),
      onEdit: canEdit ? () => _openForm(expense) : null,
      onDelete: canEdit ? () => _delete(expense) : null,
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
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Toplam harcama'),
                  Text(
                    formatMoney(total),
                    style: theme.textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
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
    );
  }
}
