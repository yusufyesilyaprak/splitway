import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../models/group.dart';
import '../utils/formatters.dart';
import 'item_menu.dart';
import 'member_avatar.dart';

/// Harcama kartı. [onEdit] ve [onDelete] null ise menü gösterilmez.
class ExpenseTile extends StatelessWidget {
  const ExpenseTile({
    super.key,
    required this.expense,
    required this.group,
    this.onEdit,
    this.onDelete,
  });

  final Expense expense;
  final Group group;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canEdit = onEdit != null && onDelete != null;
    return Card(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, canEdit ? 4 : 16, 12),
        child: Row(
          children: [
            MemberAvatar(group: group, uid: expense.paidBy),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(expense.title, style: theme.textTheme.titleMedium),
                  Text(
                    '${group.nameOf(expense.paidBy)} ödedi · ${formatDate(expense.date)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatMoney(expense.amountTry),
                  style: theme.textTheme.titleMedium,
                ),
                if (expense.currency != 'TRY')
                  Text(
                    formatMoney(expense.amount, expense.currency),
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
            if (canEdit) ItemMenu(onEdit: onEdit!, onDelete: onDelete!),
          ],
        ),
      ),
    );
  }
}
