import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../models/expense.dart';
import '../../models/expense_category.dart';
import '../../models/group.dart';
import '../../models/place.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/landmarks.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/responsive.dart';
import '../../widgets/scene_app_bar.dart';

/// Harcama ekleme ve düzenleme. [expense] verilirse düzenleme modunda açılır.
class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({super.key, required this.group, this.expense});

  final Group group;
  final Expense? expense;

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.expense?.title);
  late final _shop = TextEditingController(text: widget.expense?.shop);
  late final _amount = TextEditingController(
    text: widget.expense?.amount.toStringAsFixed(2).replaceAll('.', ','),
  );
  late String _currency = widget.expense?.currency ?? 'TRY';
  late String _paidBy =
      widget.expense?.paidBy ?? context.read<AuthProvider>().uid;
  late String? _placeId = widget.expense?.placeId;
  late ExpenseCategory _category =
      widget.expense?.category ?? ExpenseCategory.other;
  late DateTime _date = widget.expense?.date ?? DateTime.now();
  late final Stream<List<Place>> _places = context
      .read<FirestoreService>()
      .watchPlaces(widget.group.id);

  Timer? _debounce;
  String? _preview;
  bool _isLoading = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _title.dispose();
    _shop.dispose();
    _amount.dispose();
    super.dispose();
  }

  /// Yazma durduktan 500 ms sonra TL karşılığını sunucudan sorar (debounce).
  void _schedulePreview() {
    _debounce?.cancel();
    setState(() => _preview = null);
    final amount = parseAmount(_amount.text);
    if (_currency == 'TRY' || amount == null || amount <= 0) return;
    _debounce = Timer(
      const Duration(milliseconds: 500),
      () => _loadPreview(amount, _currency),
    );
  }

  Future<void> _loadPreview(double amount, String currency) async {
    String text;
    try {
      final result = await context.read<ApiService>().convertToTry(
        amount,
        currency,
      );
      text = '≈ ${formatMoney(result)}';
    } on AppException catch (e) {
      text = e.message;
    }
    // Cevap beklenirken tutar veya para birimi değiştiyse eski sonucu gösterme.
    if (mounted &&
        parseAmount(_amount.text) == amount &&
        _currency == currency) {
      setState(() => _preview = text);
    }
  }

  void _onPlaceChanged(String? id, List<Place> places) {
    setState(() => _placeId = id);
    // Yeni harcamada, seçilen ülkenin para birimini öner.
    final currency = places.where((p) => p.id == id).firstOrNull?.currency;
    if (widget.expense == null &&
        _amount.text.isEmpty &&
        supportedCurrencies.contains(currency)) {
      setState(() => _currency = currency!);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final api = context.read<ApiService>();
    final firestore = context.read<FirestoreService>();
    final uid = context.read<AuthProvider>().uid;
    final old = widget.expense;
    final amount = parseAmount(_amount.text)!;
    final sameMoney =
        old != null && old.amount == amount && old.currency == _currency;

    setState(() => _isLoading = true);
    final ok = await runWithMessage(context, () async {
      // Tutar değişmediyse eski kur korunur, başlık düzeltmek borcu değiştirmez.
      final amountTry = sameMoney
          ? old.amountTry
          : await api.convertToTry(amount, _currency);
      await firestore.saveExpense(
        widget.group.id,
        Expense(
          id: old?.id ?? '',
          title: _title.text.trim(),
          shop: _shop.text.trim(),
          category: _category,
          amount: amount,
          currency: _currency,
          amountTry: amountTry,
          paidBy: _paidBy,
          placeId: _placeId,
          createdBy: old?.createdBy ?? uid,
          date: _date,
        ),
      );
    });
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SceneAppBar(
        title: widget.expense == null ? 'Harcama ekle' : 'Harcamayı düzenle',
        landmark: Landmark.galata,
        child: Text(widget.group.name),
      ),
      body: Form(
        key: _formKey,
        child: FormBody(
          children: [
            TextFormField(
              controller: _title,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Başlık',
                hintText: 'Akşam yemeği',
              ),
              validator: Validators.required,
            ),
            _buildCategoryField(),
            TextFormField(
              controller: _shop,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Dükkân adı (isteğe bağlı)',
                hintText: 'Alışveriş yaptığınız yer',
              ),
            ),
            _buildPlaceField(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Tutar',
                      helperText: _preview,
                      helperMaxLines: 2,
                    ),
                    validator: Validators.amount,
                    onChanged: (_) => _schedulePreview(),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    // Yer seçilince para birimi değişebilir, key alanı yeniler.
                    key: ValueKey(_currency),
                    initialValue: _currency,
                    isExpanded: true,
                    borderRadius: BorderRadius.circular(16),
                    menuMaxHeight: 360,
                    decoration: const InputDecoration(labelText: 'Birim'),
                    items: [
                      for (final code in supportedCurrencies)
                        DropdownMenuItem(value: code, child: Text(code)),
                    ],
                    onChanged: (value) {
                      _currency = value!;
                      _schedulePreview();
                    },
                  ),
                ),
              ],
            ),
            DropdownButtonFormField<String>(
              initialValue: widget.group.memberIds.contains(_paidBy)
                  ? _paidBy
                  : null,
              isExpanded: true,
              borderRadius: BorderRadius.circular(16),
              menuMaxHeight: 360,
              decoration: const InputDecoration(labelText: 'Ödeyen'),
              items: [
                for (final uid in widget.group.memberIds)
                  DropdownMenuItem(
                    value: uid,
                    child: Row(
                      spacing: 10,
                      children: [
                        MemberAvatar(group: widget.group, uid: uid, size: 24),
                        Expanded(
                          child: Text(
                            widget.group.nameOf(uid),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              validator: (value) =>
                  value == null ? 'Ödeyen kişiyi seçin' : null,
              onChanged: (value) => _paidBy = value!,
            ),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text('Tarih: ${formatDate(_date)}'),
            ),
            LoadingButton(
              label: 'Kaydet',
              isLoading: _isLoading,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryField() => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final category in ExpenseCategory.values)
        ChoiceChip(
          avatar: Icon(category.icon, color: category.color),
          showCheckmark: false,
          label: Text(category.label),
          selected: _category == category,
          selectedColor: category.color.withValues(alpha: 0.2),
          onSelected: (_) => setState(() => _category = category),
        ),
    ],
  );

  Widget _buildPlaceField() => StreamBuilder<List<Place>>(
    stream: _places,
    builder: (context, snapshot) {
      final places = snapshot.data ?? const [];
      // Seçili yer sonradan silinmişse alan boş görünür.
      final exists = places.any((place) => place.id == _placeId);
      return DropdownButtonFormField<String?>(
        key: ValueKey(places.length),
        initialValue: exists ? _placeId : null,
        isExpanded: true,
        borderRadius: BorderRadius.circular(16),
        menuMaxHeight: 360,
        decoration: const InputDecoration(labelText: 'Yer (isteğe bağlı)'),
        items: [
          const DropdownMenuItem(child: Text('Seçilmedi')),
          for (final place in places)
            DropdownMenuItem(value: place.id, child: Text(place.name)),
        ],
        onChanged: (id) => _onPlaceChanged(id, places),
      );
    },
  );
}
