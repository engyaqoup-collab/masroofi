import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../controllers/masroofi_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/currency_formatter.dart';
import '../models/models.dart';

class QuickAddSheet extends StatefulWidget {
  final TransactionType initialType;
  final TransactionModel? existing;
  final VoidCallback? onOpenVoiceNotes;
  final VoidCallback? onOpenWorkSchedule;

  const QuickAddSheet({
    super.key,
    this.initialType = TransactionType.expense,
    this.existing,
    this.onOpenVoiceNotes,
    this.onOpenWorkSchedule,
  });

  static Future<void> show(
    BuildContext context, {
    TransactionType initialType = TransactionType.expense,
    TransactionModel? existing,
    VoidCallback? onOpenVoiceNotes,
    VoidCallback? onOpenWorkSchedule,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => QuickAddSheet(
        initialType: initialType,
        existing: existing,
        onOpenVoiceNotes: onOpenVoiceNotes,
        onOpenWorkSchedule: onOpenWorkSchedule,
      ),
    );
  }

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  late TransactionType _type;
  late TransactionCategory _category;
  final _amountCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String? _selectedGoalId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ctrl = context.read<MasroofiController>();
    final ex = widget.existing;
    if (ex != null) {
      _type = ex.type;
      _category = ex.category;
      final displayVal = CurrencyFormatter.convertFromIqd(
        ex.amountIqd,
        ctrl.currency,
        usdToIqdRate: ctrl.usdToIqdRate,
      );
      _amountCtrl.text = ctrl.currency.decimals == 0
          ? displayVal.round().toString()
          : displayVal.toStringAsFixed(2);
      _titleCtrl.text = ex.title;
      _noteCtrl.text = ex.subtitle;
      _selectedDate = ex.date;
      _selectedGoalId = ex.goalId;
    } else {
      _type = widget.initialType;
      _category = TransactionCategory.forType(_type).first;
      if (ctrl.goals.isNotEmpty) {
        _selectedGoalId = ctrl.goals.first.id;
      }
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _setType(TransactionType next) {
    setState(() {
      _type = next;
      _category = TransactionCategory.forType(next).first;
      _error = null;
    });
  }

  Future<void> _save() async {
    final ctrl = context.read<MasroofiController>();
    final parsed = CurrencyFormatter.parseInput(_amountCtrl.text);
    if (parsed == null || parsed <= 0) {
      setState(() => _error = 'يرجى إدخال مبلغ صحيح أكبر من صفر');
      return;
    }

    final amountIqd = CurrencyFormatter.convertToIqd(
      parsed,
      ctrl.currency,
      usdToIqdRate: ctrl.usdToIqdRate,
    );

    if (widget.existing != null) {
      await ctrl.updateTransaction(
        widget.existing!.copyWith(
          title: _titleCtrl.text.trim().isEmpty
              ? _category.label
              : _titleCtrl.text.trim(),
          subtitle: _noteCtrl.text.trim(),
          amountIqd: amountIqd,
          type: _type,
          category: _category,
          date: _selectedDate,
          goalId: _type == TransactionType.saving ? _selectedGoalId : null,
        ),
      );
    } else {
      await ctrl.addTransaction(
        title: _titleCtrl.text.trim().isEmpty
            ? _category.label
            : _titleCtrl.text.trim(),
        subtitle: _noteCtrl.text.trim(),
        amountIqd: amountIqd,
        type: _type,
        category: _category,
        date: _selectedDate,
        goalId: _type == TransactionType.saving ? _selectedGoalId : null,
      );
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final ctrl = context.watch<MasroofiController>();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final cats = TransactionCategory.forType(_type);
    final isEditing = widget.existing != null;
    final presets = ctrl.currency == AppCurrency.iqd
        ? const [5000, 10000, 25000, 50000, 100000]
        : const [10, 25, 50, 100, 250];

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isEditing ? 'تعديل العملية' : 'إضافة سريعة',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
            const SizedBox(height: 14),

            // Quick jump actions for Voice Note & Shift
            if (!isEditing &&
                (widget.onOpenVoiceNotes != null ||
                    widget.onOpenWorkSchedule != null)) ...[
              Row(
                children: [
                  if (widget.onOpenVoiceNotes != null)
                    Expanded(
                      child: _QuickShortcutChip(
                        icon: Icons.mic_rounded,
                        label: 'ملاحظة صوتية',
                        color: c.gold,
                        onTap: () {
                          Navigator.pop(context);
                          widget.onOpenVoiceNotes!();
                        },
                      ),
                    ),
                  if (widget.onOpenVoiceNotes != null &&
                      widget.onOpenWorkSchedule != null)
                    const SizedBox(width: 10),
                  if (widget.onOpenWorkSchedule != null)
                    Expanded(
                      child: _QuickShortcutChip(
                        icon: Icons.schedule_rounded,
                        label: 'تعديل شفت اليوم',
                        color: c.duty,
                        onTap: () {
                          Navigator.pop(context);
                          widget.onOpenWorkSchedule!();
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
            ],

            // Segmented Transaction Type selector
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: c.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: Row(
                children: TransactionType.values.map((t) {
                  final active = _type == t;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _setType(t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: active ? c.surface : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: active
                              ? Border.all(color: c.borderGold, width: 1)
                              : null,
                        ),
                        child: Text(
                          t.label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                            color: active
                                ? (t == TransactionType.income
                                    ? c.income
                                    : t == TransactionType.expense
                                        ? c.expense
                                        : c.gold)
                                : c.textMuted,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Amount input
            TextField(
              controller: _amountCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: '0',
                suffixText: ctrl.currency.symbol,
                suffixStyle: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.gold,
                ),
                errorText: _error,
              ),
            ),
            const SizedBox(height: 10),

            // Iraqi quick amount presets
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: presets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final p = presets[idx];
                  return ActionChip(
                    label: Text(
                      p.toString(),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                    backgroundColor: c.surfaceSubtle,
                    side: BorderSide(color: c.border),
                    onPressed: () {
                      setState(() {
                        _amountCtrl.text = p.toString();
                        _error = null;
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 14),

            // Category picker
            Text(
              'التصنيف',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cats.map((cat) {
                final selected = _category == cat;
                return ChoiceChip(
                  selected: selected,
                  showCheckmark: false,
                  avatar: Icon(
                    cat.icon,
                    size: 17,
                    color: selected
                        ? (c.isDark ? const Color(0xFF1A160B) : Colors.white)
                        : c.gold,
                  ),
                  label: Text(
                    cat.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? (c.isDark ? const Color(0xFF1A160B) : Colors.white)
                          : c.textPrimary,
                    ),
                  ),
                  selectedColor: c.gold,
                  backgroundColor: c.surfaceSubtle,
                  side: BorderSide(color: selected ? c.gold : c.border),
                  onSelected: (_) => setState(() => _category = cat),
                );
              }).toList(),
            ),

            if (_type == TransactionType.saving && ctrl.goals.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _selectedGoalId,
                decoration: const InputDecoration(
                  labelText: 'هدف الادخار',
                  prefixIcon: Icon(Icons.flag_rounded),
                ),
                items: ctrl.goals
                    .map(
                      (g) => DropdownMenuItem(
                        value: g.id,
                        child: Text(g.title),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _selectedGoalId = v),
              ),
            ],

            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: 'الوصف (اختياري)',
                hintText: _category.label,
                prefixIcon: const Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'ملاحظة أو مكان (اختياري)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 18),

            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: c.gold,
                foregroundColor:
                    c.isDark ? const Color(0xFF1A160B) : Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                isEditing ? 'حفظ التعديل' : 'حفظ العملية',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickShortcutChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickShortcutChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Material(
      color: c.surfaceSubtle,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
