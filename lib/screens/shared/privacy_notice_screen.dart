import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/backend_config.dart';
import '../../utils/localized_copy.dart';
import '../../constants.dart';

class PrivacyNoticeScreen extends StatelessWidget {
  const PrivacyNoticeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isKazakh = Localizations.localeOf(context).languageCode == 'kk';
    return Scaffold(
      appBar: AppBar(
        title: Text(localizedCopy(
          context,
          ru: 'Конфиденциальность и данные',
          kk: 'Құпиялық және деректер',
        )),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            isKazakh
                ? '$appName қолданбасында өңделетін деректер'
                : 'Данные, обрабатываемые приложением «$appName»',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Text(
            isKazakh
                ? 'Аккаунт ашу үшін телефон нөмірі мен көрсетілген аты қолданылады. '
                    'Бронь кезінде мейрамханаға келу уақыты, қонақ саны және сіз қалдырған пікір жіберіледі. '
                    'Таңдаулылар мен бронь күйі аккаунтқа байланысты сақталады.'
                : 'Для аккаунта используются номер телефона и указанное имя. '
                    'Для бронирования передаются время визита, число гостей и оставленный вами комментарий. '
                    'Избранное и статус брони привязаны к аккаунту.',
          ),
          const SizedBox(height: 16),
          Text(
            isKazakh
                ? 'Бұлттық режимде деректер Supabase қызметіндегі дерекқорда сақталып, '
                    'рұқсаттармен шектеледі. Демо режимінде деректер осы құрылғыда сақталады. '
                    'Ресторан профиліне қосылған фотолар бұлтқа жүктеледі. '
                    'Карта төлемі мен жарнама трекингі қосылмаған.'
                : 'В облачном режиме данные хранятся в Supabase с ограничением доступа. '
                    'В демо-режиме данные сохраняются на этом устройстве. Фотографии '
                    'профиля ресторана загружаются в облачное хранилище. Оплата картой '
                    'и рекламное отслеживание не подключены.',
          ),
          const SizedBox(height: 16),
          Text(
            isKazakh
                ? 'Қонақ аккаунтын қолданба ішінен жоюға болады; оған байланысты '
                    'броньдар, пікірлер және тапсырыстар да өшіріледі. Мейрамхана '
                    'иесінің аккаунтын жою үшін деректер иелігін беру тәртібін '
                    'алдымен оператор анықтауы керек.'
                : 'Гостевой аккаунт можно удалить в приложении; связанные брони, '
                    'отзывы и заказы также удаляются. Перед удалением аккаунта '
                    'владельца ресторана оператор должен определить порядок передачи данных.',
          ),
          const SizedBox(height: 16),
          Text(
            isKazakh
                ? 'Жарияламас бұрын заңды оператордың атауы, байланыс деректері, '
                    'сақтау мерзімі және деректер бойынша өтініш беру жолы '
                    'көрсетілген толық құпиялық саясатын жариялау қажет.'
                : 'Перед публикацией нужно указать юридическое лицо, контактные '
                    'данные, срок хранения и способ подачи запросов по персональным данным.',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),
          if (_isWebLink(BackendConfig.privacyPolicyUrl))
            OutlinedButton.icon(
              onPressed: () => _openPolicy(context),
              icon: const Icon(Icons.open_in_new),
              label: Text(localizedCopy(
                context,
                ru: 'Открыть политику конфиденциальности',
                kk: 'Құпиялық саясатын ашу',
              )),
            ),
          if (_isWebLink(BackendConfig.accountDeletionUrl))
            OutlinedButton.icon(
              onPressed: () => _openDeletionPage(context),
              icon: const Icon(Icons.delete_outline),
              label: Text(localizedCopy(
                context,
                ru: 'Запросить удаление аккаунта на сайте',
                kk: 'Аккаунтты сайт арқылы жоюға өтініш беру',
              )),
            ),
        ],
      ),
    );
  }

  bool _isWebLink(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  Future<void> _openPolicy(BuildContext context) =>
      _openConfiguredLink(context, BackendConfig.privacyPolicyUrl);

  Future<void> _openDeletionPage(BuildContext context) =>
      _openConfiguredLink(context, BackendConfig.accountDeletionUrl);

  Future<void> _openConfiguredLink(BuildContext context, String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(localizedCopy(
            context,
            ru: 'Не удалось открыть страницу',
            kk: 'Бетті ашу мүмкін болмады',
          )),
        ));
      }
    }
  }
}
