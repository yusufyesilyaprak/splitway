import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/exceptions.dart';
import '../../models/country.dart';
import '../../models/place.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/flag_image.dart';
import '../../widgets/landmarks.dart';
import '../../widgets/loading_button.dart';
import '../../widgets/place_card.dart';
import '../../widgets/responsive.dart';
import '../../widgets/scene_app_bar.dart';

/// Yer ekleme ve düzenleme. [place] verilirse düzenleme modunda açılır.
class PlaceFormScreen extends StatefulWidget {
  const PlaceFormScreen({super.key, required this.groupId, this.place});

  final String groupId;
  final Place? place;

  @override
  State<PlaceFormScreen> createState() => _PlaceFormScreenState();
}

class _PlaceFormScreenState extends State<PlaceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _countryFocus = FocusNode();
  late final _name = TextEditingController(text: widget.place?.name);
  late final _country = TextEditingController(text: widget.place?.country);
  late final _note = TextEditingController(text: widget.place?.note);
  late int _priority = widget.place?.priority ?? 2;

  /// Listeden seçilen ülke. Elle yazılırsa null kalır, bayrak ve para birimi
  /// boş kaydedilir (sunucu kapalıyken de yer eklenebilsin diye).
  late Country? _selected = switch (widget.place) {
    final place? when place.countryCode.isNotEmpty => Country(
      name: place.country,
      code: place.countryCode,
      currency: place.currency,
      flagUrl: place.flagUrl,
    ),
    _ => null,
  };
  bool _isLoading = false;
  String? _searchError;

  @override
  void dispose() {
    _countryFocus.dispose();
    _name.dispose();
    _country.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Her harfte istek atmamak için yazma durana kadar 400 ms bekler (debounce).
  Future<List<Country>> _search(TextEditingValue value) async {
    final query = value.text.trim();
    if (query.length < 2 || query == _selected?.name) return const [];
    final api = context.read<ApiService>();
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted || _country.text.trim() != query) return const [];
    try {
      final results = await api.searchCountries(query);
      if (mounted) setState(() => _searchError = null);
      return results;
    } on AppException catch (e) {
      if (mounted) setState(() => _searchError = e.message);
      return const [];
    }
  }

  void _onCountryChanged(String text) {
    // Seçimden sonra metin değiştirildiyse eski bayrak artık geçersizdir.
    if (_selected != null && text.trim() != _selected!.name) {
      setState(() => _selected = null);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final firestore = context.read<FirestoreService>();
    final uid = context.read<AuthProvider>().uid;
    final place = Place(
      id: widget.place?.id ?? '',
      name: _name.text.trim(),
      country: _country.text.trim(),
      countryCode: _selected?.code ?? '',
      currency: _selected?.currency ?? '',
      flagUrl: _selected?.flagUrl ?? '',
      note: _note.text.trim(),
      priority: _priority,
      visited: widget.place?.visited ?? false,
      createdBy: widget.place?.createdBy ?? uid,
    );

    setState(() => _isLoading = true);
    final ok = await runWithMessage(
      context,
      () => firestore.savePlace(widget.groupId, place),
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SceneAppBar(
        title: widget.place == null ? 'Yer ekle' : 'Yeri düzenle',
        landmark: Landmark.eiffel,
        child: const Text('Sıradaki durak neresi?'),
      ),
      body: Form(
        key: _formKey,
        child: FormBody(
          children: [
            TextFormField(
              controller: _name,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Yer adı',
                hintText: 'Roma',
              ),
              validator: Validators.required,
            ),
            _buildCountryField(),
            SegmentedButton<int>(
              segments: [
                for (final MapEntry(:key, :value) in priorityLabels.entries)
                  ButtonSegment(value: key, label: Text(value)),
              ],
              selected: {_priority},
              onSelectionChanged: (value) =>
                  setState(() => _priority = value.first),
            ),
            TextFormField(
              controller: _note,
              maxLength: 500,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Not (isteğe bağlı)',
              ),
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

  Widget _buildCountryField() => Autocomplete<Country>(
    textEditingController: _country,
    focusNode: _countryFocus,
    displayStringForOption: (country) => country.name,
    optionsBuilder: _search,
    onSelected: (country) => setState(() => _selected = country),
    optionsViewBuilder: (_, onSelected, options) => Align(
      alignment: Alignment.topLeft,
      child: Card(
        elevation: 6,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: ListView(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            children: [
              for (final country in options)
                ListTile(
                  leading: FlagImage(url: country.flagUrl),
                  title: Text(country.name),
                  onTap: () => onSelected(country),
                ),
            ],
          ),
        ),
      ),
    ),
    fieldViewBuilder: (_, controller, focusNode, _) => TextFormField(
      controller: controller,
      focusNode: focusNode,
      maxLength: 80,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: 'Ülke',
        helperMaxLines: 2,
        helperText: switch ((_selected, _searchError)) {
          (final country?, _) => 'Para birimi: ${country.currency}',
          (_, final error?) => '$error. Ülkeyi elle yazabilirsiniz.',
          _ => 'Listeden seçerseniz bayrak ve para birimi eklenir',
        },
        prefixIcon: _selected == null
            ? null
            : Padding(
                padding: const EdgeInsets.all(10),
                child: FlagImage(url: _selected!.flagUrl),
              ),
      ),
      validator: Validators.required,
      onChanged: _onCountryChanged,
    ),
  );
}
