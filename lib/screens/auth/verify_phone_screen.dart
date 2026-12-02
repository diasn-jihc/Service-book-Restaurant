import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/user.dart';
import '../../theme/app_theme.dart';
import '../../utils/localized_copy.dart';

class VerifyPhoneScreen extends StatefulWidget {
  const VerifyPhoneScreen({
    super.key,
    required this.phone,
    required this.onVerify,
    required this.onResend,
  });

  final String phone;
  final Future<AppUser?> Function(String code) onVerify;
  final Future<void> Function() onResend;

  @override
  State<VerifyPhoneScreen> createState() => _VerifyPhoneScreenState();
}

class _VerifyPhoneScreenState extends State<VerifyPhoneScreen> {
  final _codeController = TextEditingController();
  Timer? _resendTimer;
  int _resendSeconds = 30;
  bool _busy = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _startResendCooldown();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    _resendSeconds = 30;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() {
        if (_resendSeconds > 0) _resendSeconds--;
        if (_resendSeconds == 0) timer.cancel();
      });
    });
  }

  Future<void> _verify() async {
    final tr = context.tr;
    if (_codeController.text.trim().length != 6) {
      setState(() => _error = tr(
            'Введите шестизначный код из SMS.',
            'SMS-тегі алты таңбалы кодты енгізіңіз.',
          ));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final user = await widget.onVerify(_codeController.text.trim());
      if (!mounted) return;
      if (user == null) {
        setState(() {
          _busy = false;
          _error = tr(
            'Не удалось подтвердить номер. Проверьте код и попробуйте снова.',
            'Нөмір расталмады. Кодты тексеріп, қайта көріңіз.',
          );
        });
        return;
      }
      Navigator.of(context).pop(user);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = tr(
          'Не удалось проверить код. Проверьте интернет и повторите попытку.',
          'Кодты тексеру мүмкін болмады. Интернетті тексеріп, қайта көріңіз.',
        );
      });
    }
  }

  Future<void> _resend() async {
    if (_resendSeconds > 0 || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.onResend();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _notice = context.tr('Код отправлен повторно.', 'Код қайта жіберілді.');
      });
      _startResendCooldown();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = context.tr(
          'Не удалось отправить код. Проверьте интернет и попробуйте позже.',
          'Код жіберілмеді. Интернетті тексеріп, кейінірек көріңіз.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Scaffold(
      appBar:
          AppBar(title: Text(tr('Подтверждение телефона', 'Телефонды растау'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(tr(
            'Введите код из SMS, отправленного на ${widget.phone}.',
            '${widget.phone} нөміріне келген SMS кодын енгізіңіз.',
          )),
          const SizedBox(height: 20),
          TextField(
            controller: _codeController,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            decoration: InputDecoration(
              labelText: tr('Код подтверждения', 'Растау коды'),
              prefixIcon: const Icon(Icons.sms_outlined),
            ),
            onChanged: (_) {
              if (_error != null || _notice != null) {
                setState(() {
                  _error = null;
                  _notice = null;
                });
              }
            },
          ),
          if (_error != null || _notice != null) ...[
            const SizedBox(height: 8),
            Text(
              _error ?? _notice!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _error == null
                    ? freeColor
                    : Theme.of(context).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _verify,
            child: _busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(tr('Подтвердить номер', 'Нөмірді растау')),
          ),
          TextButton(
            onPressed: _busy || _resendSeconds > 0 ? null : _resend,
            child: Text(_resendSeconds > 0
                ? tr('Повторно отправить через $_resendSeconds с',
                    'Қайта жіберу: $_resendSeconds с')
                : tr('Отправить код ещё раз', 'Кодты қайта жіберу')),
          ),
        ],
      ),
    );
  }
}
