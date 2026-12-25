import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../controllers/masroofi_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_date_utils.dart';
import '../models/models.dart';
import '../widgets/common_widgets.dart';
import 'settings_screen.dart';

class WorkScreen extends StatefulWidget {
  final int initialSubTab; // 0 = الجدول, 1 = المنبه, 2 = الصوت
  const WorkScreen({super.key, this.initialSubTab = 0});

  @override
  State<WorkScreen> createState() => _WorkScreenState();
}

class _WorkScreenState extends State<WorkScreen> {
  late int _subTab;

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab.clamp(0, 2);
  }

  @override
  void didUpdateWidget(covariant WorkScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSubTab != oldWidget.initialSubTab) {
      setState(() => _subTab = widget.initialSubTab.clamp(0, 2));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'دوامي وملاحظاتي',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                            Text(
                              'جدول العمل، المنبه التلقائي، والتسجيل الصوتي',
                              style:
                                  TextStyle(fontSize: 12.5, color: c.textMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'الإعدادات',
                        style: IconButton.styleFrom(
                          backgroundColor: c.surface,
                          side: BorderSide(color: c.border),
                        ),
                        icon: Icon(Icons.settings_outlined, color: c.gold),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: c.surfaceSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.border),
                    ),
                    child: Row(
                      children: [
                        _SubTabBtn(
                          label: 'الجدول',
                          icon: Icons.calendar_month_rounded,
                          selected: _subTab == 0,
                          onTap: () => setState(() => _subTab = 0),
                        ),
                        _SubTabBtn(
                          label: 'المنبه',
                          icon: Icons.alarm_rounded,
                          selected: _subTab == 1,
                          onTap: () => setState(() => _subTab = 1),
                        ),
                        _SubTabBtn(
                          label: 'الصوت',
                          icon: Icons.mic_rounded,
                          selected: _subTab == 2,
                          onTap: () => setState(() => _subTab = 2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _subTab == 0
                  ? const _ScheduleSubTab()
                  : _subTab == 1
                      ? const _AlarmSubTab()
                      : const _VoiceNotesSubTab(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubTabBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SubTabBtn({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? c.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: selected ? Border.all(color: c.borderGold) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? c.gold : c.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? c.textPrimary : c.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 1. FLEXIBLE SCHEDULE & SHIFT OVERRIDES SUB-TAB
// ============================================================================
class _ScheduleSubTab extends StatefulWidget {
  const _ScheduleSubTab();

  @override
  State<_ScheduleSubTab> createState() => _ScheduleSubTabState();
}

class _ScheduleSubTabState extends State<_ScheduleSubTab> {
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);

  Future<void> _pickDefaultTime(BuildContext context, bool isStart) async {
    final ctrl = context.read<MasroofiController>();
    final cfg = ctrl.settings.scheduleConfig;
    final current = isStart ? cfg.defaultStartMinutes : cfg.defaultEndMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    final mins = picked.hour * 60 + picked.minute;
    await ctrl.setDefaultShiftHours(
      isStart ? mins : cfg.defaultStartMinutes,
      isStart ? cfg.defaultEndMinutes : mins,
    );
  }

  Future<void> _showDayOverrideSheet(BuildContext context, DateTime day) async {
    final ctrl = context.read<MasroofiController>();
    final current = ctrl.shiftForDay(day);
    var type = current.type;
    var startMins = current.startMinutes;
    var endMins = current.endMinutes;
    final noteCtrl = TextEditingController(text: current.note);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final c = ctx.mc;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              24 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'تعديل دوام ${AppDateUtils.weekdayFull(day.weekday)} (${AppDateUtils.shortDateLabel(day)})',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ShiftType.values.map((t) {
                      final active = type == t;
                      return ChoiceChip(
                        selected: active,
                        showCheckmark: false,
                        avatar: Icon(t.icon,
                            size: 16, color: active ? Colors.white : t.color),
                        label: Text(
                          t.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: active ? Colors.white : c.textPrimary,
                          ),
                        ),
                        selectedColor: t.color,
                        backgroundColor: c.surfaceSubtle,
                        side: BorderSide(color: active ? t.color : c.border),
                        onSelected: (_) => setSheetState(() => type = t),
                      );
                    }).toList(),
                  ),
                  if (type.isWorking) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: TimeOfDay(
                                  hour: startMins ~/ 60,
                                  minute: startMins % 60,
                                ),
                              );
                              if (picked != null) {
                                setSheetState(
                                  () => startMins =
                                      picked.hour * 60 + picked.minute,
                                );
                              }
                            },
                            icon: const Icon(Icons.login_rounded, size: 17),
                            label: Text(
                              'بداية: ${AppDateUtils.formatMinutesOfDay(startMins)}',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: TimeOfDay(
                                  hour: endMins ~/ 60,
                                  minute: endMins % 60,
                                ),
                              );
                              if (picked != null) {
                                setSheetState(
                                  () => endMins =
                                      picked.hour * 60 + picked.minute,
                                );
                              }
                            },
                            icon: const Icon(Icons.logout_rounded, size: 17),
                            label: Text(
                              'نهاية: ${AppDateUtils.formatMinutesOfDay(endMins)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ملاحظة للدوام (اختياري)',
                      hintText: 'مثال: شفت مسائي أو خفارة طوارئ',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (current.isOverride) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              await ctrl.clearDayOverride(day);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                            child: const Text('إرجاع للجدول'),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: c.gold,
                            foregroundColor: c.isDark
                                ? const Color(0xFF1A160B)
                                : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onPressed: () async {
                            await ctrl.setDayOverride(
                              day: day,
                              type: type,
                              startMinutes: startMins,
                              endMinutes: endMins,
                              note: noteCtrl.text,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                          child: const Text(
                            'حفظ وتحديث المنبه',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final ctrl = context.watch<MasroofiController>();
    final cfg = ctrl.settings.scheduleConfig;
    final todayShift = ctrl.todayShift;
    final daysInMonth =
        DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final startOffset = AppDateUtils.weekOrder.indexOf(firstDay.weekday);
    final todayKey = AppDateUtils.dateKey(DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 118),
      children: [
        // Today's shift highlight card
        LuxuryCard(
          goldBorder: true,
          heroGlow: true,
          onTap: () => _showDayOverrideSheet(context, DateTime.now()),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: todayShift.type.color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  todayShift.type.icon,
                  color: todayShift.type.color,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'دوام اليوم • ${todayShift.type.label}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      todayShift.isWorking
                          ? '${todayShift.rangeLabel} (${AppDateUtils.formatShiftDuration(todayShift.startMinutes, todayShift.endMinutes)})'
                          : 'يوم راحة — اضغط للتعديل إذا عندك شفت',
                      style: TextStyle(fontSize: 12.5, color: c.textMuted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.edit_calendar_rounded, color: c.gold),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Fixed weekly schedule card
        LuxuryCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'أيام الدوام الثابتة بالأسبوع',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: AppDateUtils.weekOrder.map((wd) {
                  final active = cfg.workingWeekdays.contains(wd);
                  return GestureDetector(
                    onTap: () => ctrl.toggleWorkingWeekday(wd),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? c.gold : c.surfaceSubtle,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: active ? c.gold : c.border,
                        ),
                      ),
                      child: Text(
                        AppDateUtils.weekdayShort(wd),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: active
                              ? (c.isDark
                                  ? const Color(0xFF1A160B)
                                  : Colors.white)
                              : c.textMuted,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDefaultTime(context, true),
                      icon: const Icon(Icons.login_rounded, size: 16),
                      label: Text(
                        'من ${AppDateUtils.formatMinutesOfDay(cfg.defaultStartMinutes)}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDefaultTime(context, false),
                      icon: const Icon(Icons.logout_rounded, size: 16),
                      label: Text(
                        'إلى ${AppDateUtils.formatMinutesOfDay(cfg.defaultEndMinutes)}',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Interactive monthly calendar with per-day override markers
        LuxuryCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => setState(() {
                      _visibleMonth = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month - 1,
                      );
                    }),
                  ),
                  Expanded(
                    child: Text(
                      AppDateUtils.monthYearLabel(_visibleMonth),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => setState(() {
                      _visibleMonth = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month + 1,
                      );
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: AppDateUtils.weekOrder
                    .map(
                      (wd) => Expanded(
                        child: Text(
                          AppDateUtils.weekdayShort(wd),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: c.textMuted,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: startOffset + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemBuilder: (_, idx) {
                  if (idx < startOffset) return const SizedBox.shrink();
                  final dayNum = idx - startOffset + 1;
                  final date =
                      DateTime(_visibleMonth.year, _visibleMonth.month, dayNum);
                  final shift = ctrl.shiftForDay(date);
                  final isToday = AppDateUtils.dateKey(date) == todayKey;

                  return GestureDetector(
                    onTap: () => _showDayOverrideSheet(context, date),
                    child: Container(
                      decoration: BoxDecoration(
                        color: shift.isOverride
                            ? shift.type.color.withValues(alpha: 0.22)
                            : shift.isWorking
                                ? c.goldSoft.withValues(alpha: 0.55)
                                : c.surfaceSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isToday
                              ? c.gold
                              : shift.isOverride
                                  ? shift.type.color
                                  : Colors.transparent,
                          width: isToday ? 1.8 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNum',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: isToday || shift.isOverride
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: shift.isWorking
                                  ? c.textPrimary
                                  : c.textMuted,
                            ),
                          ),
                          Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.only(top: 2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: shift.isWorking
                                  ? shift.type.color
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
              Text(
                'اضغط على أي يوم لتحديده كـ: شفت خاص، خفارة، إجازة، أو دوام إضافي.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: c.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 2. WORK ALARM SUB-TAB
// ============================================================================
class _AlarmSubTab extends StatelessWidget {
  const _AlarmSubTab();

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final ctrl = context.watch<MasroofiController>();
    final alarm = ctrl.settings.alarmConfig;
    final nextAlarm = ctrl.nextAlarmAt;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 118),
      children: [
        LuxuryCard(
          goldBorder: true,
          heroGlow: true,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: alarm.enabled ? c.goldSoft : c.surfaceSubtle,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  alarm.enabled
                      ? Icons.alarm_on_rounded
                      : Icons.alarm_off_rounded,
                  color: alarm.enabled ? c.gold : c.textMuted,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alarm.enabled
                          ? 'منبه الدوام مفعّل'
                          : 'منبه الدوام متوقف',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      nextAlarm == null
                          ? 'فعّل المنبه لتذكيرك قبل بداية شفتك تلقائياً'
                          : 'القادم: ${AppDateUtils.relativeDayLabel(nextAlarm)} الساعة ${AppDateUtils.formatMinutesOfDay(nextAlarm.hour * 60 + nextAlarm.minute)}',
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                  ],
                ),
              ),
              Switch(
                value: alarm.enabled,
                onChanged: (v) =>
                    ctrl.updateAlarmConfig(alarm.copyWith(enabled: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LuxuryCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'وقت التنبيه قبل بداية الدوام',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const [10, 15, 30, 45, 60].map((m) {
                  final selected = alarm.leadMinutes == m;
                  return ChoiceChip(
                    selected: selected,
                    showCheckmark: false,
                    label: Text(
                      '$m دقيقة',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? (c.isDark
                                ? const Color(0xFF1A160B)
                                : Colors.white)
                            : c.textPrimary,
                      ),
                    ),
                    selectedColor: c.gold,
                    backgroundColor: c.surfaceSubtle,
                    side: BorderSide(color: selected ? c.gold : c.border),
                    onSelected: (_) => ctrl.updateAlarmConfig(
                      alarm.copyWith(leadMinutes: m),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Divider(color: c.border),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تنبيه عند نهاية الدوام'),
                subtitle: const Text('يذكرك بتسجيل مصاريف اليوم'),
                value: alarm.endShiftEnabled,
                onChanged: (v) => ctrl.updateAlarmConfig(
                  alarm.copyWith(endShiftEnabled: v),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('صوت المنبه'),
                value: alarm.soundEnabled,
                onChanged: (v) => ctrl.updateAlarmConfig(
                  alarm.copyWith(soundEnabled: v),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('اهتزاز'),
                value: alarm.vibrateEnabled,
                onChanged: (v) => ctrl.updateAlarmConfig(
                  alarm.copyWith(vibrateEnabled: v),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: () async {
            final ok = await ctrl.testAlarmNow();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'تم إرسال إشعار تجريبي للمنبه!'
                        : 'تعذر عرض الإشعار — تأكد من تفعيل صلاحية الإشعارات.',
                  ),
                ),
              );
            }
          },
          style: FilledButton.styleFrom(
            backgroundColor: c.gold,
            foregroundColor: c.isDark ? const Color(0xFF1A160B) : Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.notifications_active_rounded),
          label: const Text(
            'تجربة إشعار المنبه الآن',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 3. VOICE NOTES SUB-TAB
// ============================================================================
class _VoiceNotesSubTab extends StatefulWidget {
  const _VoiceNotesSubTab();

  @override
  State<_VoiceNotesSubTab> createState() => _VoiceNotesSubTabState();
}

class _VoiceNotesSubTabState extends State<_VoiceNotesSubTab> {
  final _titleCtrl = TextEditingController();
  Timer? _tickTimer;
  int _recordSeconds = 0;
  bool _isRecording = false;
  String _selectedTag = 'ملاحظة عامة';

  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;
  PlayerState _playerState = PlayerState.stopped;
  Duration _position = Duration.zero;
  String? _activeFilePath;

  static const _tags = ['ملاحظة عامة', 'مصروف', 'دوام وشفت', 'تذكير مهمة'];

  @override
  void initState() {
    super.initState();
    final voice = context.read<MasroofiController>().voiceService;
    _stateSub = voice.playerStateStream.listen((s) {
      if (mounted) {
        setState(() {
          _playerState = s;
          if (s == PlayerState.completed || s == PlayerState.stopped) {
            _position = Duration.zero;
          }
        });
      }
    });
    _posSub = voice.positionStream.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _stateSub?.cancel();
    _posSub?.cancel();
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleRecord() async {
    final ctrl = context.read<MasroofiController>();
    if (_isRecording) {
      _tickTimer?.cancel();
      final result = await ctrl.voiceService.stopRecording();
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });
      if (result != null) {
        await ctrl.addVoiceNote(
          title: _titleCtrl.text,
          filePath: result.path,
          durationSeconds: result.durationSeconds,
          tag: _selectedTag,
        );
        _titleCtrl.clear();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تم حفظ الملاحظة الصوتية بنجاح')),
          );
        }
      }
      return;
    }

    final started = await ctrl.voiceService.startRecording();
    if (started == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('يرجى السماح بصلاحية الميكروفون لتسجيل الملاحظة'),
          ),
        );
      }
      return;
    }

    setState(() {
      _isRecording = true;
      _recordSeconds = 0;
    });
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordSeconds++);
    });
  }

  Future<void> _cancelRecord() async {
    _tickTimer?.cancel();
    await context.read<MasroofiController>().voiceService.cancelRecording();
    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final ctrl = context.watch<MasroofiController>();
    final notes = ctrl.voiceNotes;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 118),
      children: [
        LuxuryCard(
          goldBorder: _isRecording,
          heroGlow: true,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  hintText: 'عنوان الملاحظة الصوتية (اختياري)...',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _tags.map((t) {
                    final active = _selectedTag == t;
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        selected: active,
                        showCheckmark: false,
                        label: Text(
                          t,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: active
                                ? (c.isDark
                                    ? const Color(0xFF1A160B)
                                    : Colors.white)
                                : c.textPrimary,
                          ),
                        ),
                        selectedColor: c.gold,
                        backgroundColor: c.surfaceSubtle,
                        side: BorderSide(color: active ? c.gold : c.border),
                        onSelected: (_) => setState(() => _selectedTag = t),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isRecording) ...[
                    IconButton.filledTonal(
                      onPressed: _cancelRecord,
                      style: IconButton.styleFrom(
                        backgroundColor: c.expenseBg,
                        foregroundColor: c.expense,
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                    const SizedBox(width: 18),
                  ],
                  GestureDetector(
                    onTap: _toggleRecord,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: _isRecording ? null : c.goldGradient,
                        color: _isRecording ? c.expense : null,
                        boxShadow: [
                          BoxShadow(
                            color: (_isRecording ? c.expense : c.gold)
                                .withValues(alpha: 0.4),
                            blurRadius: _isRecording ? 26 : 16,
                            spreadRadius: _isRecording ? 4 : 0,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                        color: _isRecording
                            ? Colors.white
                            : const Color(0xFF1A160B),
                        size: 36,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _isRecording
                    ? 'جاري التسجيل... ${AppDateUtils.formatDurationClock(_recordSeconds)}'
                    : 'اضغط على الميكروفون لبدء تسجيل ملاحظة',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _isRecording ? c.expense : c.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionHeader(title: 'التسجيلات المحفوظة (${notes.length})'),
        const SizedBox(height: 10),
        if (notes.isEmpty)
          const EmptyStateCard(
            icon: Icons.graphic_eq_rounded,
            title: 'لا توجد ملاحظات صوتية',
            subtitle:
                'سجّل مصاريفك أو ملاحظات دوامك بصوتك وارجع لها بأي وقت بسهولة.',
          )
        else
          ...notes.map((note) {
            final isPlaying = _activeFilePath == note.filePath &&
                _playerState == PlayerState.playing;
            final progress = _activeFilePath == note.filePath &&
                    note.durationSeconds > 0
                ? (_position.inSeconds / note.durationSeconds).clamp(0.0, 1.0)
                : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LuxuryCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton.filled(
                          onPressed: () {
                            setState(() => _activeFilePath = note.filePath);
                            ctrl.voiceService.togglePlay(note.filePath);
                          },
                          style: IconButton.styleFrom(
                            backgroundColor: c.goldSoft,
                            foregroundColor: c.gold,
                          ),
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                note.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              Text(
                                '${note.tag} • ${AppDateUtils.relativeDayLabel(note.createdAt)} • ${AppDateUtils.formatDurationClock(note.durationSeconds)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: c.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'مشاركة',
                          icon: Icon(Icons.share_outlined,
                              size: 19, color: c.textMuted),
                          onPressed: () {
                            SharePlus.instance.share(
                              ShareParams(
                                files: [XFile(note.filePath)],
                                text: note.title,
                              ),
                            );
                          },
                        ),
                        IconButton(
                          tooltip: 'حذف',
                          icon: Icon(Icons.delete_outline_rounded,
                              size: 20, color: c.expense),
                          onPressed: () => ctrl.deleteVoiceNote(note.id),
                        ),
                      ],
                    ),
                    if (_activeFilePath == note.filePath) ...[
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        borderRadius: BorderRadius.circular(4),
                        backgroundColor: c.surfaceSubtle,
                        valueColor: AlwaysStoppedAnimation(c.gold),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
