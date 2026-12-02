import 'package:flutter/material.dart';

import '../utils/localized_copy.dart';

/// Поле пароля с кнопкой «показать / скрыть».
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Пароль',
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String? value)? validator;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      decoration: InputDecoration(
        labelText: widget.label,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _hidden
              ? tr('Показать пароль', 'Құпиясөзді көрсету')
              : tr('Скрыть пароль', 'Құпиясөзді жасыру'),
          icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
      validator: widget.validator,
    );
  }
}
