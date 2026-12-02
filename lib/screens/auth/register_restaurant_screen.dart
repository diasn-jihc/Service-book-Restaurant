import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_bloc.dart';
import '../../blocs/city_cubit.dart';
import '../../blocs/data_cubit.dart';
import '../../models/restaurant.dart';
import '../../models/user.dart';
import '../../utils/localized_copy.dart';
import '../../utils/actions.dart';
import '../../utils/cuisine_localization.dart';
import '../../utils/formatters.dart';
import '../../utils/phone.dart';
import '../../widgets/city_picker.dart';
import '../../widgets/field_decoration.dart';
import '../../widgets/password_field.dart';
import '../../widgets/photo_picker_row.dart';
import '../../widgets/section_title.dart';
import 'verify_phone_screen.dart';

/// Регистрация ресторана: аккаунт администратора + данные заведения.
class RegisterRestaurantScreen extends StatefulWidget {
  const RegisterRestaurantScreen({super.key});

  @override
  State<RegisterRestaurantScreen> createState() =>
      _RegisterRestaurantScreenState();
}

class _RegisterRestaurantScreenState extends State<RegisterRestaurantScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _adminCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _passCtrl;
  late final TextEditingController _pass2Ctrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _descCtrl;

  late String _city;
  String _cuisine = cuisines.first;
  int _open = 600; // 10:00
  int _close = 1380; // 23:00
  int _tablesCount = 6;
  List<String> _photos = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _adminCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _passCtrl = TextEditingController();
    _pass2Ctrl = TextEditingController();
    _nameCtrl = TextEditingController();
    _addressCtrl = TextEditingController();
    _descCtrl = TextEditingController();
    _city = context.read<CityCubit>().state;
  }

  @override
  void dispose() {
    _adminCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _pass2Ctrl.dispose();
    _nameCtrl.dispose();
    _addressCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _chooseCity() async {
    final city = await pickCity(context, _city);
    if (city != null) setState(() => _city = city);
  }

  Future<void> _pickTime(bool isOpen) async {
    final current = isOpen ? _open : _close;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (current ~/ 60) % 24, minute: current % 60),
    );
    if (picked == null) return;
    setState(() {
      final minutes = picked.hour * 60 + picked.minute;
      if (isOpen) {
        _open = minutes;
      } else {
        _close = minutes;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_open == _close) {
      showMessage(context, 'Время открытия и закрытия не должно совпадать');
      return;
    }

    setState(() => _busy = true);
    late final AuthResult result;
    try {
      result = await context.data.run(
        (repo) => repo.registerRestaurant(
          adminName: _adminCtrl.text,
          phone: _phoneCtrl.text,
          password: _passCtrl.text,
          name: _nameCtrl.text,
          city: _city,
          address: _addressCtrl.text,
          cuisine: _cuisine,
          description: _descCtrl.text,
          openMinutes: _open,
          closeMinutes: _close,
          tablesCount: _tablesCount,
          photos: _photos,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(
        context,
        '${context.tr('Не удалось зарегистрировать ресторан', 'Мейрамхананы тіркеу сәтсіз болды')}: $error',
      );
      return;
    }
    if (!mounted) return;
    setState(() => _busy = false);

    if (result.requiresPhoneVerification) {
      final phone = result.verificationPhone!;
      final dataCubit = context.data;
      var phoneVerified = false;
      final user = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => VerifyPhoneScreen(
            phone: phone,
            onVerify: (code) async {
              if (!phoneVerified) {
                final verified = await dataCubit.run(
                  (repo) => repo.verifyGuestPhone(phone, code),
                );
                if (verified == null) return null;
                phoneVerified = true;
              }
              return dataCubit.run(
                (repo) => repo.finishRestaurantRegistration(
                  adminName: _adminCtrl.text,
                  phone: phone,
                  name: _nameCtrl.text,
                  city: _city,
                  address: _addressCtrl.text,
                  cuisine: _cuisine,
                  description: _descCtrl.text,
                  openMinutes: _open,
                  closeMinutes: _close,
                  tablesCount: _tablesCount,
                  photos: _photos,
                ),
              );
            },
            onResend: () => dataCubit.run(
              (repo) => repo.resendPhoneSignupCode(phone),
            ),
          ),
        ),
      );
      if (!mounted || user == null) return;
      context.read<AuthBloc>().add(SessionStarted(user));
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    final user = result.user;
    if (user == null) {
      showMessage(context, result.error ?? 'Не удалось зарегистрироваться');
      return;
    }
    context.read<AuthBloc>().add(SessionStarted(user));
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Scaffold(
      appBar: AppBar(
          title: Text(tr('Регистрация ресторана', 'Мейрамхананы тіркеу'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            SectionTitle(tr('Аккаунт администратора', 'Әкімші аккаунты')),
            TextFormField(
              controller: _adminCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: fieldDecoration(
                  tr('Ваше имя и фамилия', 'Аты-жөніңіз'), Icons.person),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? tr('Введите имя и фамилию', 'Аты-жөніңізді енгізіңіз')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s\(\)]')),
              ],
              decoration: fieldDecoration(
                  tr('Номер телефона', 'Телефон нөмірі'), Icons.phone,
                  hint: '+7 701 123 45 67'),
              validator: (v) => isValidPhone(v ?? '')
                  ? null
                  : tr('Введите номер телефона', 'Телефон нөмірін енгізіңіз'),
            ),
            const SizedBox(height: 14),
            PasswordField(
              controller: _passCtrl,
              label: tr(
                  'Пароль (минимум 6 символов)', 'Құпиясөз (кемінде 6 таңба)'),
              validator: (v) => (v == null || v.length < 6)
                  ? tr('Пароль слишком короткий', 'Құпиясөз тым қысқа')
                  : null,
            ),
            const SizedBox(height: 14),
            PasswordField(
              controller: _pass2Ctrl,
              label: tr('Повторите пароль', 'Құпиясөзді қайталаңыз'),
              validator: (v) => v != _passCtrl.text
                  ? tr('Пароли не совпадают', 'Құпиясөздер сәйкес емес')
                  : null,
            ),
            SectionTitle(tr('О ресторане', 'Мейрамхана туралы')),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: fieldDecoration(
                  tr('Название ресторана', 'Мейрамхана атауы'),
                  Icons.storefront),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? tr('Введите название', 'Атауын енгізіңіз')
                  : null,
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _chooseCity,
              icon: const Icon(Icons.location_city),
              label: Text(tr('Город: $_city', 'Қала: $_city')),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _addressCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: fieldDecoration(tr('Адрес', 'Мекенжай'), Icons.place,
                  hint: tr('ул. Абая, 150', 'Абай көшесі, 150')),
              validator: (v) => (v == null || v.trim().length < 3)
                  ? tr('Введите адрес', 'Мекенжайды енгізіңіз')
                  : null,
            ),
            const SizedBox(height: 16),
            Text(tr('Кухня', 'Асхана түрі')),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in cuisines)
                  ChoiceChip(
                    avatar: Icon(cuisineIcon(c), size: 18),
                    label: Text(localizedCuisine(context, c)),
                    selected: _cuisine == c,
                    onSelected: (_) => setState(() => _cuisine = c),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration:
                  fieldDecoration(tr('Описание', 'Сипаттама'), Icons.notes),
            ),
            SectionTitle(
                tr('Часы работы и столы', 'Жұмыс уақыты мен үстелдер')),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(true),
                    icon: const Icon(Icons.wb_sunny_outlined),
                    label: Text(tr('Открытие ${minutesLabel(_open)}',
                        'Ашылуы ${minutesLabel(_open)}')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickTime(false),
                    icon: const Icon(Icons.nightlight_outlined),
                    label: Text(tr('Закрытие ${minutesLabel(_close)}',
                        'Жабылуы ${minutesLabel(_close)}')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.table_restaurant),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(
                        tr('Количество столов в зале', 'Залдағы үстел саны'))),
                IconButton.filledTonal(
                  tooltip: tr('Уменьшить число столов', 'Үстел санын азайту'),
                  onPressed: _tablesCount > 1
                      ? () => setState(() => _tablesCount--)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 40,
                  child: Text('$_tablesCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                IconButton.filled(
                  tooltip: tr('Увеличить число столов', 'Үстел санын көбейту'),
                  onPressed: _tablesCount < 60
                      ? () => setState(() => _tablesCount++)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                tr(
                  'Кабинки, террасу и количество мест можно настроить '
                      'позже в личном кабинете.',
                  'Бөлмелерді, жазғы алаңды және орын санын кейін жеке кабинеттен баптай аласыз.',
                ),
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
            SectionTitle(tr('Фото ресторана', 'Мейрамхана фотолары')),
            PhotoPickerRow(
              photos: _photos,
              onChanged: (photos) => setState(() => _photos = photos),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Text(
                      tr('Зарегистрировать ресторан', 'Мейрамхананы тіркеу')),
            ),
          ],
        ),
      ),
    );
  }
}

