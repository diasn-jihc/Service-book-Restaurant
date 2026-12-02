import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_bloc.dart';
import '../../blocs/data_cubit.dart';
import '../../utils/actions.dart';
import '../../utils/localized_copy.dart';
import '../../utils/phone.dart';
import '../../widgets/app_card.dart';
import '../../widgets/field_decoration.dart';
import '../../widgets/password_field.dart';

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key, this.initialPhone = ''});

  final String initialPhone;

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _phone;
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  Timer? _resendTimer;
  int _resendSeconds = 0;
  bool _sent = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _phone = TextEditingController(text: widget.initialPhone);
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phone.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() {
        if (_resendSeconds > 0) _resendSeconds--;
        if (_resendSeconds == 0) timer.cancel();
      });
    });
  }

  Future<void> _sendCode() async {
    if (_busy || _resendSeconds > 0) return;
    if (!_sent && !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.data
          .run((repo) => repo.sendPasswordRecoveryCode(_phone.text.trim()));
      if (!mounted) return;
      setState(() => _sent = true);
      showMessage(
        context,
        context.tr(
          'SMS-код отправлен на ${normalizePhone(_phone.text)}',
          'SMS коды ${normalizePhone(_phone.text)} нөміріне жіберілді',
        ),
      );
      _startCooldown();
    } catch (error) {
      if (mounted) setState(() => _error = _readableError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveNewPassword() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await context.data.run((repo) => repo.finishPasswordRecovery(
            phone: _phone.text.trim(),
            code: _code.text.trim(),
            newPassword: _password.text,
          ));
      if (!mounted) return;
      if (user == null) {
        setState(() => _error = context.tr(
              'Аккаунт не найден. Проверьте номер телефона.',
              'Аккаунт табылмады. Телефон нөмірін тексеріңіз.',
            ));
        return;
      }
      context.read<AuthBloc>().add(SessionStarted(user));
      showMessage(
        context,
        context.tr('Пароль обновлён. Вы вошли в аккаунт.',
            'Құпиясөз жаңартылды. Аккаунтқа кірдіңіз.'),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (mounted) setState(() => _error = _readableError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _readableError(Object error) {
    final message = error.toString().replaceFirst('Exception: ', '');
    return message.length > 220 ? '${message.substring(0, 220)}…' : message;
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Scaffold(
      appBar: AppBar(
          title:
              Text(tr('Восстановление пароля', 'Құпиясөзді қалпына келтіру'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppCard(
              child: Text(_sent
                  ? tr(
                      'Введите код из SMS и задайте новый пароль.',
                      'SMS кодын енгізіп, жаңа құпиясөз орнатыңыз.',
                    )
                  : tr(
                      'Укажите номер телефона аккаунта. Мы отправим SMS-код для подтверждения.',
                      'Аккаунттағы телефон нөмірін енгізіңіз. Растау үшін SMS код жібереміз.',
                    )),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _phone,
              enabled: !_sent,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s()]')),
              ],
              decoration: fieldDecoration(
                tr('Номер телефона', 'Телефон нөмірі'),
                Icons.phone,
                hint: '+7 701 123 45 67',
              ),
              validator: (value) => isValidPhone(value ?? '')
                  ? null
                  : tr('Введите номер +7XXXXXXXXXX',
                      '+7XXXXXXXXXX нөмірін енгізіңіз'),
            ),
            if (_sent) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _code,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(8),
                ],
                decoration: fieldDecoration(
                    tr('Код из SMS', 'SMS коды'), Icons.sms_outlined),
                validator: (value) => (value?.trim().length ?? 0) < 4
                    ? tr('Введите код из SMS', 'SMS кодын енгізіңіз')
                    : null,
              ),
              const SizedBox(height: 14),
              PasswordField(
                controller: _password,
                label: tr('Новый пароль', 'Жаңа құпиясөз'),
                validator: (value) => (value?.length ?? 0) < 6
                    ? tr('Минимум 6 символов', 'Кемінде 6 таңба')
                    : null,
              ),
              const SizedBox(height: 14),
              PasswordField(
                controller: _confirmation,
                label:
                    tr('Повторите новый пароль', 'Жаңа құпиясөзді қайталаңыз'),
                validator: (value) => value != _password.text
                    ? tr('Пароли не совпадают', 'Құпиясөздер сәйкес емес')
                    : null,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : (_sent ? _saveNewPassword : _sendCode),
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_sent
                      ? tr('Сохранить новый пароль', 'Жаңа құпиясөзді сақтау')
                      : tr('Отправить код', 'Код жіберу')),
            ),
            if (_sent) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy || _resendSeconds > 0 ? null : _sendCode,
                child: Text(_resendSeconds > 0
                    ? tr('Повторно отправить через $_resendSeconds с',
                        'Қайта жіберу: $_resendSeconds с')
                    : tr('Отправить код ещё раз', 'Кодты қайта жіберу')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
