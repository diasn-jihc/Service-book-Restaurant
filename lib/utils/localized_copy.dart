import 'package:flutter/widgets.dart';

String localizedCopy(
  BuildContext context, {
  required String ru,
  required String kk,
}) =>
    Localizations.localeOf(context).languageCode == 'kk' ? kk : ru;

extension AppLocaleCopy on BuildContext {
  String tr(String ru, String kk) => localizedCopy(this, ru: ru, kk: kk);

  bool get isKazakh => Localizations.localeOf(this).languageCode == 'kk';
}
