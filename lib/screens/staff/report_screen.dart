import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth_bloc.dart';
import '../../blocs/data_cubit.dart';
import '../../models/food_order.dart';
import '../../services/report_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../utils/actions.dart';
import '../../widgets/app_card.dart';

/// Отчёт за день: можно скопировать или сохранить в файл.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late final Map<PaymentMethod, TextEditingController> _controllers;
  bool _loadingSaved = true;
  bool _saving = false;
  DateTime? _closedAt;
  String? _closedByName;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final method in PaymentMethod.values)
        method: TextEditingController(),
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSaved());
  }

  Future<void> _loadSaved() async {
    try {
      final date = dayKeyFormat.format(DateTime.now());
      final record = await context.data.repo
          .shiftReconciliation(widget.restaurantId, date);
      if (!mounted) return;
      if (record != null) {
        for (final method in PaymentMethod.values) {
          final amount = record.actualAmounts[method];
          if (amount != null) _controllers[method]!.text = '$amount';
        }
        setState(() {
          _closedAt = record.closedAt;
          _closedByName = context.data.repo.userById(record.closedById)?.name;
          _loadingSaved = false;
        });
      } else {
        setState(() => _loadingSaved = false);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingSaved = false);
      showMessage(context, 'Не удалось загрузить закрытие смены: $error');
    }
  }

  Future<void> _saveShift() async {
    final actual = _actualPayments;
    if (actual.length != PaymentMethod.values.length) {
      showMessage(context, 'Укажите фактическую сумму по каждому способу');
      return;
    }
    final staffId = context.read<AuthBloc>().state.user?.id;
    if (staffId == null) return;
    setState(() => _saving = true);
    try {
      await context.data.run((repository) => repository.saveShiftReconciliation(
            restaurantId: widget.restaurantId,
            serviceDate: dayKeyFormat.format(DateTime.now()),
            actualAmounts: actual,
            staffId: staffId,
          ));
      if (!mounted) return;
      setState(() {
        _saving = false;
        _closedAt = DateTime.now();
        _closedByName = context.read<AuthBloc>().state.user?.name;
      });
      showMessage(context, 'Закрытие смены сохранено');
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, 'Не удалось сохранить закрытие: $error');
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Map<PaymentMethod, int> get _actualPayments => {
        for (final entry in _controllers.entries)
          if (entry.value.text.trim().isNotEmpty &&
              int.tryParse(entry.value.text.trim()) != null)
            entry.key: int.parse(entry.value.text.trim()),
      };

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final expected = expectedNetPaymentsToday(repo, widget.restaurantId);
    final actual = _actualPayments;
    final text = buildDayReport(
      repo,
      widget.restaurantId,
      actualPayments: actual,
      reconciliationClosedAt: _closedAt,
      reconciliationClosedBy: _closedByName,
    );
    final allCounted = actual.length == PaymentMethod.values.length;
    final balanced = allCounted &&
        PaymentMethod.values.every(
          (method) => actual[method] == expected[method],
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Отчёт и сверка смены')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Фактически получено, ₸',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                const Text(
                  'Сверьте суммы с кассой, POS-терминалом и Kaspi. '
                  'Эти значения попадут в отчёт при экспорте.',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 12),
                for (final method in PaymentMethod.values) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(method.title),
                              Text('Ожидается: ${money(expected[method] ?? 0)}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.black54)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 150,
                          child: TextField(
                            controller: _controllers[method],
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              hintText: 'Факт',
                              suffixText: '₸',
                              isDense: true,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (allCounted)
                  Row(
                    children: [
                      Icon(
                        balanced ? Icons.check_circle : Icons.warning_amber,
                        color: balanced ? freeColor : reservedColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(balanced
                            ? 'Суммы по всем способам совпадают'
                            : 'Проверьте расхождения в отчёте ниже'),
                      ),
                    ],
                  ),
                if (_closedAt != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Сохранено ${dateTimeFormat.format(_closedAt!)}'
                    '${_closedByName == null ? '' : ' · $_closedByName'}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: allCounted && !_saving && !_loadingSaved
                      ? _saveShift
                      : null,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.lock_clock),
                  label: Text(_closedAt == null
                      ? 'Сохранить закрытие смены'
                      : 'Обновить закрытие смены'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(child: SelectableText(text)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: text));
                    if (context.mounted) showMessage(context, 'Скопировано');
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Копировать'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final path = await saveReportFile(text);
                    if (!context.mounted) return;
                    showMessage(
                        context,
                        path == null
                            ? 'В веб-версии файл не сохраняется'
                            : 'Сохранено: $path');
                  },
                  icon: const Icon(Icons.save_alt),
                  label: const Text('В файл'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
