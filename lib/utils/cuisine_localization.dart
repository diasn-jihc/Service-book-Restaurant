import 'package:flutter/widgets.dart';

import 'localized_copy.dart';

String localizedCuisine(BuildContext context, String cuisine) {
  if (!context.isKazakh) return cuisine;
  return switch (cuisine) {
    'Казахская' => 'Қазақ асханасы',
    'Европейская' => 'Еуропа асханасы',
    'Итальянская' => 'Италия асханасы',
    'Японская' => 'Жапон асханасы',
    'Гриль и стейки' => 'Гриль және стейктер',
    'Восточная' => 'Шығыс асханасы',
    'Фастфуд' => 'Фастфуд',
    'Кофейня' => 'Кофехана',
    _ => cuisine,
  };
}
