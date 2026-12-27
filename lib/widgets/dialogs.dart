import 'package:flutter/material.dart';

import '../core/exceptions.dart';
import 'loading_button.dart';

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Geri alınamayan işlemlerden önce onay ister.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
  String action = 'Sil',
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// [action]'ı çalıştırır, hata olursa SnackBar ile gösterir.
/// Başarılıysa true döner.
Future<bool> runWithMessage(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (success != null && context.mounted) showMessage(context, success);
    return true;
  } on AppException catch (e) {
    if (context.mounted) showMessage(context, e.message);
    return false;
  }
}

/// Tek metin alanlı dialog. [onSubmit] başarılı olunca kapanır, hata olursa
/// mesajı alanın altında gösterir ve açık kalır.
class TextPromptDialog extends StatefulWidget {
  const TextPromptDialog({
    super.key,
    required this.title,
    required this.label,
    required this.action,
    required this.validator,
    required this.onSubmit,
    this.initialValue = '',
    this.capitalization = TextCapitalization.sentences,
  });

  final String title;
  final String label;
  final String action;
  final String initialValue;
  final TextCapitalization capitalization;
  final FormFieldValidator<String> validator;
  final Future<void> Function(String value) onSubmit;

  @override
  State<TextPromptDialog> createState() => _TextPromptDialogState();
}

class _TextPromptDialogState extends State<TextPromptDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initialValue);
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_controller.text.trim());
      if (mounted) Navigator.pop(context);
    } on AppException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: widget.capitalization,
          decoration: InputDecoration(
            labelText: widget.label,
            errorText: _error,
            errorMaxLines: 3,
          ),
          validator: widget.validator,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        LoadingButton(
          label: widget.action,
          isLoading: _isLoading,
          onPressed: _submit,
        ),
      ],
    );
  }
}
