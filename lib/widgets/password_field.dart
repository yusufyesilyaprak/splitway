import 'package:flutter/material.dart';

/// Göz simgesiyle açılıp gizlenebilen şifre alanı.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    this.controller,
    this.label = 'Şifre',
    this.helperText,
    this.textInputAction,
    this.autofillHints,
    this.validator,
    this.onSubmitted,
  });

  final TextEditingController? controller;
  final String label;
  final String? helperText;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _isHidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: _isHidden,
    textInputAction: widget.textInputAction,
    autofillHints: widget.autofillHints,
    decoration: InputDecoration(
      labelText: widget.label,
      helperText: widget.helperText,
      suffixIcon: IconButton(
        tooltip: _isHidden ? 'Şifreyi göster' : 'Şifreyi gizle',
        icon: Icon(
          _isHidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
        onPressed: () => setState(() => _isHidden = !_isHidden),
      ),
    ),
    validator: widget.validator,
    onFieldSubmitted: (_) => widget.onSubmitted?.call(),
  );
}
