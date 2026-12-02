import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/language_cubit.dart';

class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LanguageCubit, Locale>(
      builder: (context, locale) => DropdownButtonFormField<String>(
        initialValue: locale.languageCode,
        decoration: const InputDecoration(
          labelText: 'Интерфейс тілі / Язык интерфейса',
          prefixIcon: Icon(Icons.language),
        ),
        items: const [
          DropdownMenuItem(value: 'ru', child: Text('Русский')),
          DropdownMenuItem(value: 'kk', child: Text('Қазақша')),
        ],
        onChanged: (value) {
          if (value != null) context.read<LanguageCubit>().select(value);
        },
      ),
    );
  }
}
