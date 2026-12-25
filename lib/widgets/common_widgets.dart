import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';

class AppBrandLogo extends StatelessWidget {
  final double size;
  const AppBrandLogo({super.key, this.size = 76});

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: [
          BoxShadow(
            color: c.gold.withValues(alpha: c.isDark ? 0.22 : 0.18),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset(
          'assets/icon/app_icon_rounded.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class LuxuryCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool goldBorder;
  final bool heroGlow;
  final VoidCallback? onTap;
  final double borderRadius;

  const LuxuryCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.goldBorder = false,
    this.heroGlow = false,
    this.onTap,
    this.borderRadius = 22,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final decoration = BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(borderRadius),
      gradient: heroGlow
          ? RadialGradient(
              center: const Alignment(-0.75, -1.1),
              radius: 1.55,
              colors: [
                c.heroGlow,
                c.surface,
                c.surfaceElevated,
              ],
            )
          : null,
      border: Border.all(
        color: goldBorder ? c.borderGold : c.border,
        width: goldBorder ? 1.15 : 1.0,
      ),
      boxShadow: [
        BoxShadow(
          color: c.shadow,
          blurRadius: heroGlow ? 28 : 16,
          offset: Offset(0, heroGlow ? 10 : 5),
        ),
      ],
    );

    final content = Container(
      decoration: decoration,
      padding: padding,
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(borderRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

/// Smooth golden cubic-Bezier balance curve matching `masrofi_obsidian_gold_1`.
class HeroBalanceChart extends StatelessWidget {
  final List<double> values;
  final double height;

  const HeroBalanceChart({
    super.key,
    required this.values,
    this.height = 104,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _HeroChartPainter(
          values: values,
          lineColor: c.goldBright,
          accentColor: c.gold,
          isDark: c.isDark,
        ),
      ),
    );
  }
}

class _HeroChartPainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color accentColor;
  final bool isDark;

  _HeroChartPainter({
    required this.values,
    required this.lineColor,
    required this.accentColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final range = (maxV - minV).abs() < 1 ? 1.0 : (maxV - minV);

    const padX = 10.0;
    const padTop = 16.0;
    const padBottom = 14.0;
    final usableW = size.width - padX * 2;
    final usableH = size.height - padTop - padBottom;

    final pts = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = padX + (usableW * i / (values.length - 1));
      final norm = (values[i] - minV) / range;
      final y = padTop + usableH * (1 - norm);
      pts.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: isDark ? 0.36 : 0.25),
          accentColor.withValues(alpha: 0.01),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final glowPaint = Paint()
      ..color = lineColor.withValues(alpha: isDark ? 0.34 : 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawPath(linePath, glowPaint);

    final strokePaint = Paint()
      ..shader = LinearGradient(
        colors: [accentColor, lineColor, accentColor],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    for (var i = 1; i < pts.length - 1; i++) {
      final p = pts[i];
      final isPeak = values[i] >= values[i - 1] && values[i] >= values[i + 1];
      if (isPeak) {
        canvas.drawCircle(
          p,
          9,
          Paint()
            ..color = lineColor.withValues(alpha: isDark ? 0.35 : 0.22)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
      }
      canvas.drawCircle(p, isPeak ? 4.4 : 3.2, Paint()..color = lineColor);
      canvas.drawCircle(
        p,
        isPeak ? 2.0 : 1.3,
        Paint()..color = isDark ? const Color(0xFF17191E) : Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeroChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.isDark != isDark ||
        oldDelegate.lineColor != lineColor;
  }
}

/// Circular golden progress ring matching Savings Goal card.
class CircularGoldProgress extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final Widget? center;

  const CircularGoldProgress({
    super.key,
    required this.progress,
    this.size = 76,
    this.strokeWidth = 7.5,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress.clamp(0.0, 1.0),
              trackColor: c.surfaceSubtle,
              goldStart: c.goldDark,
              goldEnd: c.goldBright,
              strokeWidth: strokeWidth,
            ),
          ),
          ?center,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color goldStart;
  final Color goldEnd;
  final double strokeWidth;

  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.goldStart,
    required this.goldEnd,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress <= 0) return;

    final sweep = 2 * math.pi * progress;
    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [goldStart, goldEnd, goldStart],
        stops: const [0.0, 0.55, 1.0],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.trackColor != trackColor;
}

class CategoryIconBadge extends StatelessWidget {
  final TransactionCategory category;
  final TransactionType type;
  final double size;

  const CategoryIconBadge({
    super.key,
    required this.category,
    required this.type,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final Color fg;
    final Color bg;
    if (type == TransactionType.income) {
      fg = c.income;
      bg = c.incomeBg;
    } else if (type == TransactionType.saving) {
      fg = c.saving;
      bg = c.savingBg;
    } else {
      fg = c.gold;
      bg = c.surfaceSubtle;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: fg.withValues(alpha: 0.22),
          width: 1,
        ),
      ),
      child: Icon(category.icon, color: fg, size: size * 0.5),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: c.gold,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c.gold,
              ),
            ),
          ),
      ],
    );
  }
}

/// Floating pill-shaped navigation bar with centered glowing gold `+` button.
class FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onAddPressed;

  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
    required this.onAddPressed,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    final inactiveColor = c.isDark ? c.textMuted : Colors.white60;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: c.navBarBackground,
            borderRadius: BorderRadius.circular(34),
            border: Border.all(
              color: c.borderGold.withValues(alpha: c.isDark ? 0.45 : 0.3),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: c.isDark ? 0.45 : 0.22),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'الرئيسية',
                selected: currentIndex == 0,
                activeColor: c.goldBright,
                inactiveColor: inactiveColor,
                onTap: () => onSelectTab(0),
              ),
              _NavItem(
                icon: Icons.bar_chart_rounded,
                label: 'التقارير',
                selected: currentIndex == 1,
                activeColor: c.goldBright,
                inactiveColor: inactiveColor,
                onTap: () => onSelectTab(1),
              ),
              GestureDetector(
                onTap: onAddPressed,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: c.goldGradient,
                    boxShadow: [
                      BoxShadow(
                        color: c.gold.withValues(alpha: 0.42),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Color(0xFF1A160B),
                    size: 30,
                  ),
                ),
              ),
              _NavItem(
                icon: Icons.savings_rounded,
                label: 'الادخار',
                selected: currentIndex == 2,
                activeColor: c.goldBright,
                inactiveColor: inactiveColor,
                onTap: () => onSelectTab(2),
              ),
              _NavItem(
                icon: Icons.schedule_rounded,
                label: 'دوامي',
                selected: currentIndex == 3,
                activeColor: c.goldBright,
                inactiveColor: inactiveColor,
                onTap: () => onSelectTab(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 23),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.mc;
    return LuxuryCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: c.goldSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: c.gold, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: c.textMuted,
              height: 1.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: c.gold,
                foregroundColor:
                    c.isDark ? const Color(0xFF1A160B) : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
