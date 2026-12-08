import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../config/app_theme.dart';

const List<Color> chartPalette = [
  AppTheme.primaryTeal,
  AppTheme.info,
  AppTheme.warning,
  AppTheme.success,
  AppTheme.danger,
  Color(0xFF8B5CF6),
  Color(0xFF64748B),
];

String prettyLabel(String s) => s
    .split(RegExp(r'[_\s]+'))
    .where((w) => w.isNotEmpty)
    .map((w) => w[0].toUpperCase() + w.substring(1))
    .join(' ');

String compactNumber(num v) {
  if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
  return v.toStringAsFixed(v % 1 == 0 ? 0 : 1);
}

class ChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  const ChartCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class NoDataText extends StatelessWidget {
  const NoDataText({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 24),
    child: Center(
      child: Text(
        'No data available',
        style: TextStyle(color: AppTheme.textMuted),
      ),
    ),
  );
}

/// Horizontal bars with label + value; good for rankings and funnels.
class HBarChart extends StatelessWidget {
  final Map<String, double> data;
  final String Function(double) format;
  final Color? color;
  final bool prettify;
  const HBarChart({
    super.key,
    required this.data,
    required this.format,
    this.color,
    this.prettify = true,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || data.values.every((v) => v == 0)) {
      return const NoDataText();
    }
    final maxV = data.values.fold<double>(0, math.max);
    var i = 0;
    return Column(
      children: data.entries.map((e) {
        final c = color ?? chartPalette[i++ % chartPalette.length];
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      prettify ? prettyLabel(e.key) : e.key,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    format(e.value),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              LinearProgressIndicator(
                value: maxV == 0 ? 0 : e.value / maxV,
                minHeight: 7,
                color: c,
                backgroundColor: AppTheme.background,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Vertical column chart (e.g. monthly trend).
class ColumnChart extends StatelessWidget {
  final List<MapEntry<String, double>> data;
  final String Function(double) format;
  final Color color;
  const ColumnChart({
    super.key,
    required this.data,
    required this.format,
    this.color = AppTheme.primaryTeal,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || data.every((e) => e.value == 0)) {
      return const NoDataText();
    }
    final maxV = data.map((e) => e.value).fold<double>(0, math.max);
    const barArea = 130.0;
    return SizedBox(
      height: barArea + 44,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: data.map((e) {
          final h = maxV == 0 ? 0.0 : (e.value / maxV) * barArea;
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  format(e.value),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: math.max(h, e.value > 0 ? 3 : 0),
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  e.key,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  _DonutPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0, (a, b) => a + b);
    final rect = Offset(8, 8) & Size(size.width - 16, size.height - 16);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.butt;
    if (total == 0) return;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi;
      paint.color = chartPalette[i % chartPalette.length];
      canvas.drawArc(rect, start, math.max(sweep - 0.02, 0.001), false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.values != values;
}

class DonutChart extends StatelessWidget {
  final Map<String, double> data;
  final String centerLabel;
  const DonutChart({super.key, required this.data, required this.centerLabel});

  @override
  Widget build(BuildContext context) {
    final entries = data.entries.where((e) => e.value > 0).toList();
    if (entries.isEmpty) return const NoDataText();
    final total = entries.fold<double>(0, (a, e) => a + e.value);
    return Wrap(
      spacing: 24,
      runSpacing: 16,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 140,
          height: 140,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(140, 140),
                painter: _DonutPainter(entries.map((e) => e.value).toList()),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    compactNumber(total),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    centerLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < entries.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: chartPalette[i % chartPalette.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${prettyLabel(entries[i].key)}  ',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      '${entries[i].value.toInt()} (${(entries[i].value / total * 100).toStringAsFixed(0)}%)',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Responsive grid of equal-width cards (2 per row on desktop by default).
class ChartGrid extends StatelessWidget {
  final List<Widget> children;
  final int columns;
  const ChartGrid({super.key, required this.children, this.columns = 2});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 900 ? columns : 1;
        const gap = 20.0;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: children.map((e) => SizedBox(width: w, child: e)).toList(),
        );
      },
    );
  }
}
