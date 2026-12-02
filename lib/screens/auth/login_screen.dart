import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_bloc.dart';
import '../../constants.dart';
import '../../theme/app_theme.dart';
import '../../utils/localized_copy.dart';
import '../../utils/phone.dart';
import '../../widgets/app_card.dart';
import '../../widgets/auth_header.dart';
import '../../widgets/field_decoration.dart';
import '../../widgets/password_field.dart';
import 'password_recovery_screen.dart';
import 'register_guest_screen.dart';
import 'register_restaurant_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _passCtrl;

  @override
  void initState() {
    super.initState();
    _phoneCtrl = TextEditingController();
    _passCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _login() {
    if (!_formKey.currentState!.validate()) return;
    context
        .read<AuthBloc>()
        .add(LoginRequested(_phoneCtrl.text.trim(), _passCtrl.text));
  }

  void _open(Widget screen) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          previous.user == null && current.user != null,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent ?? false) {
          Navigator.of(context).maybePop();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  children: [
                    AuthHeader(
                      subtitle: tr(
                        'Рестораны, бронирование и сервис — в одном приложении',
                        'Мейрамханалар, брондау және сервис — бір қолданбада',
                      ),
                    ),
                    const SizedBox(height: 28),
                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9+\-\s()]'),
                              ),
                            ],
                            decoration: fieldDecoration(
                              tr('Номер телефона', 'Телефон нөмірі'),
                              Icons.phone,
                              hint: '+7 701 123 45 67',
                            ),
                            validator: (value) => isValidPhone(value ?? '')
                                ? null
                                : tr(
                                    'Введите номер в формате +7XXXXXXXXXX',
                                    '+7XXXXXXXXXX үлгісіндегі нөмірді енгізіңіз',
                                  ),
                          ),
                          const SizedBox(height: 14),
                          PasswordField(
                            controller: _passCtrl,
                            label: tr('Пароль', 'Құпиясөз'),
                            validator: (value) => (value == null ||
                                    value.isEmpty)
                                ? tr('Введите пароль', 'Құпиясөзді енгізіңіз')
                                : null,
                          ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _open(PasswordRecoveryScreen(
                          initialPhone: _phoneCtrl.text.trim(),
                        )),
                        icon: const Icon(Icons.lock_reset, size: 18),
                        label: Text(
                            tr('Забыли пароль?', 'Құпиясөзді ұмыттыңыз ба?')),
                      ),
                    ),
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, state) {
                        if (state.error == null) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            state.error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: busyColor),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, state) => FilledButton(
                          onPressed: state.isLoading ? null : _login,
                          child: state.isLoading
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Text(tr('Войти', 'Кіру')),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(tr('или', 'немесе')),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _open(const RegisterGuestScreen()),
                        icon: const Icon(Icons.person_add_alt_1),
                        label: Text(
                            tr('Создать аккаунт гостя', 'Қонақ аккаунтын ашу')),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _open(const RegisterRestaurantScreen()),
                        icon: const Icon(Icons.storefront),
                        label: Text(
                            tr('Подключить ресторан', 'Мейрамхананы қосу')),
                      ),
                    ),
                    if (kSeedDemoData) ...[
                      const SizedBox(height: 24),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr(
                                'Демо аккаунты (пароль $demoPassword)',
                                'Демо аккаунттар (құпиясөз $demoPassword)',
                              ),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                            Text(tr(
                                'Гость: +77000000000', 'Қонақ: +77000000000')),
                            Text(tr('Администратор: +77000000001',
                                'Әкімші: +77000000001')),
                            Text(tr('Официант: +77000000011',
                                'Даяшы: +77000000011')),
                            Text(tr(
                                'Повар: +77000000012', 'Аспаз: +77000000012')),
                            Text(tr('Шеф-повар: +77000000013',
                                'Бас аспаз: +77000000013')),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
