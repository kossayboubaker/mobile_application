import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../common/sport_energy_ui.dart';

/// Timeframe cross-filter used across Power BI style dashboards.
enum BiPeriodFilter {
  today('Auj.', 1),
  days7('7J', 7),
  days30('30J', 30),
  days90('90J', 90),
  year('1 An', 365),
  all('Tout', null);

  final String label;
  final int? days;

  const BiPeriodFilter(this.label, this.days);

  bool matches(DateTime? date, {DateTime? now}) {
    if (days == null || date == null) return true;
    final ref = now ?? DateTime.now();
    if (days == 1) {
      return date.year == ref.year &&
          date.month == ref.month &&
          date.day == ref.day;
    }
    return ref.difference(date).inDays <= days!;
  }
}

/// Computes valid period-over-period delta; returns null when baseline is missing or zero.
class BiTrendDelta {
  final double absoluteDelta;
  final double percentDelta;

  const BiTrendDelta({
    required this.absoluteDelta,
    required this.percentDelta,
  });

  static BiTrendDelta? fromComparison({
    required double? currentValue,
    required double? previousValue,
  }) {
    if (currentValue == null || previousValue == null || previousValue == 0) {
      return null;
    }
    final delta = currentValue - previousValue;
    return BiTrendDelta(
      absoluteDelta: delta,
      percentDelta: (delta / previousValue.abs()) * 100,
    );
  }
}

/// Picks a readable axis step (1, 2 or 5 × 10^n) so tick labels stay distinct.
double _niceAxisInterval(double range, {bool integerOnly = true}) {
  if (range <= 0) return 1;
  final raw = range / 4;
  final magnitude =
      math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final normalized = raw / magnitude;
  final nice = normalized <= 1
      ? 1.0
      : normalized <= 2
          ? 2.0
          : normalized <= 5
              ? 5.0
              : 10.0;
  var interval = nice * magnitude;
  if (integerOnly && interval < 1) interval = 1;
  return interval;
}

/// Interactive pill filter bar for Power BI cross-filtering.
class BiPeriodFilterBar extends StatelessWidget {
  final BiPeriodFilter selected;
  final ValueChanged<BiPeriodFilter> onChanged;
  final String? title;

  const BiPeriodFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
    this.title,
  });

  @override
  Widget build(BuildContext context) {
    final chips = Wrap(
      spacing: 6,
      runSpacing: 6,
      children: BiPeriodFilter.values.map((period) {
        final isSelected = period == selected;
        return ChoiceChip(
          label: Text(
            period.label,
            style: TextStyle(
              fontFamily: SportEnergyTextStyles.displayFont,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isSelected
                  ? SportEnergyColors.onLime
                  : SportEnergyColors.textSecondary,
            ),
          ),
          selected: isSelected,
          showCheckmark: false,
          selectedColor: SportEnergyColors.lime,
          backgroundColor: SportEnergyColors.surface,
          side: BorderSide(
            color: isSelected
                ? SportEnergyColors.lime
                : SportEnergyColors.outline,
          ),
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          onSelected: (_) => onChanged(period),
        );
      }).toList(),
    );
    if (title == null) return chips;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title!,
          style: SportEnergyTextStyles.sectionTitle,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: SportEnergySpacing.sm),
        chips,
      ],
    );
  }
}

/// Wrapper container giving every Power BI chart uniform header, subtitle, and empty state.
class BiChartCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final double? height;

  const BiChartCard({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      padding: const EdgeInsets.all(SportEnergySpacing.lg),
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
                      title,
                      style: SportEnergyTextStyles.cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: SportEnergyTextStyles.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: SportEnergySpacing.sm),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: SportEnergySpacing.lg),
          if (height != null)
            SizedBox(height: height, child: child)
          else
            child,
        ],
      ),
    ).animate().fadeIn(duration: 280.ms, curve: Curves.easeOut).slideY(
          begin: 0.03,
          end: 0,
          duration: 280.ms,
          curve: Curves.easeOut,
        );
  }
}
class BiKpiSparkCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;
  final String? badgeText;
  final List<double> sparkPoints;
  final VoidCallback? onTap;

  const BiKpiSparkCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.accentColor = SportEnergyColors.lime,
    this.badgeText,
    this.sparkPoints = const [],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.14),
                  borderRadius: SportEnergyRadius.smAll,
                ),
                child: Icon(icon, color: accentColor, size: 17),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: badgeText == null
                      ? const SizedBox.shrink()
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.14),
                            borderRadius: SportEnergyRadius.pillAll,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              badgeText!,
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: SportEnergyTextStyles.displayFont,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: SportEnergyTextStyles.metricLarge.copyWith(
              fontSize: 22,
              color: SportEnergyColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: SportEnergyTextStyles.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (sparkPoints.length >= 2) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 26,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  lineTouchData: const LineTouchData(enabled: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (int i = 0; i < sparkPoints.length; i++)
                          FlSpot(i.toDouble(), sparkPoints[i]),
                      ],
                      isCurved: true,
                      color: accentColor,
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            accentColor.withValues(alpha: 0.25),
                            accentColor.withValues(alpha: 0.0),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Interactive single/multi-series smooth area chart with Power BI dark tooltips.
class BiAreaTrendChart extends StatelessWidget {
  final List<double> values;
  final List<String> xLabels;
  final Color lineColor;
  final String unitSuffix;
  final String emptyMessage;
  final bool integerAxis;

  const BiAreaTrendChart({
    super.key,
    required this.values,
    required this.xLabels,
    this.lineColor = SportEnergyColors.lime,
    this.unitSuffix = '',
    this.emptyMessage = 'Aucune donnée disponible sur cette période.',
    this.integerAxis = false,
  });

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Text(
            emptyMessage,
            style: SportEnergyTextStyles.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final spots = [
      for (int i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i]),
    ];

    final minVal = values.reduce((a, b) => a < b ? a : b);
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final padding = (maxVal - minVal).abs() < 0.01 ? 2.0 : (maxVal - minVal) * 0.18;
    final rawMinY = minVal - padding;
    final minY = minVal >= 0 && rawMinY < 0 ? 0.0 : rawMinY;
    final maxY = maxVal + padding;
    final axisInterval = _niceAxisInterval(
      maxY - minY,
      integerOnly: integerAxis,
    );
    final decimals = axisInterval < 1 ? 1 : 0;

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: values.length == 1 ? 1.0 : (values.length - 1).toDouble(),
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: SportEnergyColors.outline.withValues(alpha: 0.55),
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: const Border(
            bottom: BorderSide(color: SportEnergyColors.outline),
            left: BorderSide(color: SportEnergyColors.outline),
          ),
        ),
        lineTouchData: LineTouchData(
          handleBuiltInTouches: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => SportEnergyColors.surfaceElevated,
            tooltipBorder: BorderSide(color: lineColor.withValues(alpha: 0.65)),
            tooltipRoundedRadius: 10,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = spot.x.toInt();
                final label = (idx >= 0 && idx < xLabels.length) ? xLabels[idx] : '';
                final suffix = unitSuffix.isEmpty ? '' : ' $unitSuffix';
                return LineTooltipItem(
                  '${label.isNotEmpty ? '$label\n' : ''}${spot.y.toStringAsFixed(1)}$suffix',
                  TextStyle(
                    fontFamily: SportEnergyTextStyles.displayFont,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: lineColor,
                  ),
                );
              }).toList();
            },
          ),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 38,
              interval: axisInterval,
              getTitlesWidget: (val, _) {
                final steps = val / axisInterval;
                if ((steps - steps.round()).abs() > 0.001) {
                  return const SizedBox.shrink();
                }
                return Text(
                  val.toStringAsFixed(decimals),
                  style: SportEnergyTextStyles.caption.copyWith(fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: 1,
              getTitlesWidget: (val, meta) {
                final idx = val.toInt();
                if (idx < 0 || idx >= xLabels.length) {
                  return const SizedBox.shrink();
                }
                final show = idx == 0 ||
                    idx == xLabels.length - 1 ||
                    (xLabels.length >= 5 && idx == xLabels.length ~/ 2);
                if (!show) return const SizedBox.shrink();
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    xLabels[idx],
                    style: SportEnergyTextStyles.caption.copyWith(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: values.length > 2,
            color: lineColor,
            barWidth: 2.8,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                radius: 3.5,
                color: lineColor,
                strokeWidth: 1.5,
                strokeColor: SportEnergyColors.background,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  lineColor.withValues(alpha: 0.28),
                  SportEnergyColors.emerald.withValues(alpha: 0.03),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Data item for Power BI bar and donut breakdown charts.
class BiCategoryValue {
  final String label;
  final double value;
  final Color color;

  const BiCategoryValue({
    required this.label,
    required this.value,
    required this.color,
  });
}

/// Vertical rounded gradient bar chart for program/KPI comparisons.
class BiBarComparisonChart extends StatelessWidget {
  final List<BiCategoryValue> items;
  final String unitSuffix;
  final String emptyMessage;

  const BiBarComparisonChart({
    super.key,
    required this.items,
    this.unitSuffix = '',
    this.emptyMessage = 'Aucune donnée à comparer.',
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Text(
            emptyMessage,
            style: SportEnergyTextStyles.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final maxY = items
        .map((e) => e.value)
        .reduce((a, b) => a > b ? a : b)
        .clamp(1.0, double.infinity);
    final chartMaxY = maxY * 1.22;
    final axisInterval = _niceAxisInterval(chartMaxY);

    return BarChart(
      BarChartData(
        maxY: chartMaxY,
        alignment: BarChartAlignment.spaceAround,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: SportEnergyColors.outline.withValues(alpha: 0.5),
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: const Border(
            bottom: BorderSide(color: SportEnergyColors.outline),
          ),
        ),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => SportEnergyColors.surfaceElevated,
            tooltipRoundedRadius: 10,
            getTooltipItem: (group, _, rod, __) {
              final item = items[group.x];
              final suffix = unitSuffix.isEmpty ? '' : ' $unitSuffix';
              return BarTooltipItem(
                '${item.label}\n${rod.toY.toStringAsFixed(0)}$suffix',
                TextStyle(
                  fontFamily: SportEnergyTextStyles.displayFont,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: item.color,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              interval: axisInterval,
              getTitlesWidget: (val, _) {
                final steps = val / axisInterval;
                if ((steps - steps.round()).abs() > 0.001) {
                  return const SizedBox.shrink();
                }
                return Text(
                  val.toStringAsFixed(0),
                  style: SportEnergyTextStyles.caption.copyWith(fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (val, meta) {
                final idx = val.toInt();
                if (idx < 0 || idx >= items.length) {
                  return const SizedBox.shrink();
                }
                final raw = items[idx].label;
                final short = raw.length > 9 ? '${raw.substring(0, 8)}…' : raw;
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    short,
                    style: SportEnergyTextStyles.caption.copyWith(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (int i = 0; i < items.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: items[i].value,
                  width: 18,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                  ),
                  gradient: LinearGradient(
                    colors: [
                      items[i].color,
                      items[i].color.withValues(alpha: 0.45),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Interactive Power BI Donut chart with touch selection and tabular legend.
class BiDonutBreakdownChart extends StatefulWidget {
  final List<BiCategoryValue> slices;
  final String centerLabel;
  final String emptyMessage;

  const BiDonutBreakdownChart({
    super.key,
    required this.slices,
    required this.centerLabel,
    this.emptyMessage = 'Aucune donnée disponible.',
  });

  @override
  State<BiDonutBreakdownChart> createState() => _BiDonutBreakdownChartState();
}

class _BiDonutBreakdownChartState extends State<BiDonutBreakdownChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final validSlices = widget.slices.where((s) => s.value > 0).toList();
    if (validSlices.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Text(
            widget.emptyMessage,
            style: SportEnergyTextStyles.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final total = validSlices.fold<double>(0, (sum, s) => sum + s.value);
    final activeSlice = (_touchedIndex >= 0 && _touchedIndex < validSlices.length)
        ? validSlices[_touchedIndex]
        : null;

    return Row(
      children: [
        Expanded(
          flex: 5,
          child: SizedBox(
            height: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    centerSpaceRadius: 40,
                    sectionsSpace: 2,
                    pieTouchData: PieTouchData(
                      touchCallback: (event, response) {
                        if (!event.isInterestedForInteractions ||
                            response == null ||
                            response.touchedSection == null) {
                          if (_touchedIndex != -1) {
                            setState(() => _touchedIndex = -1);
                          }
                          return;
                        }
                        setState(() {
                          _touchedIndex =
                              response.touchedSection!.touchedSectionIndex;
                        });
                      },
                    ),
                    sections: [
                      for (int i = 0; i < validSlices.length; i++)
                        PieChartSectionData(
                          color: validSlices[i].color,
                          value: validSlices[i].value,
                          radius: i == _touchedIndex ? 28 : 22,
                          showTitle: false,
                        ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      activeSlice != null
                          ? activeSlice.value.toStringAsFixed(0)
                          : total.toStringAsFixed(0),
                      style: SportEnergyTextStyles.metricMedium.copyWith(
                        color: activeSlice?.color ?? SportEnergyColors.textPrimary,
                      ),
                    ),
                    Text(
                      activeSlice != null ? activeSlice.label : widget.centerLabel,
                      style: SportEnergyTextStyles.caption.copyWith(fontSize: 10),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: SportEnergySpacing.md),
        Expanded(
          flex: 6,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: validSlices.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final pct = total > 0 ? ((item.value / total) * 100).round() : 0;
              final highlighted = idx == _touchedIndex;
              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: GestureDetector(
                  onTap: () => setState(
                    () => _touchedIndex = _touchedIndex == idx ? -1 : idx,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: item.color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.label,
                          style: SportEnergyTextStyles.caption.copyWith(
                            color: highlighted
                                ? SportEnergyColors.textPrimary
                                : SportEnergyColors.textSecondary,
                            fontWeight:
                                highlighted ? FontWeight.w700 : FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '$pct%',
                        style: SportEnergyTextStyles.label.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: highlighted
                              ? item.color
                              : SportEnergyColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

/// Calendar heatmap over the last 28 days computed strictly from real timestamps.
class BiCalendarHeatmap extends StatelessWidget {
  final List<DateTime> eventDates;
  final Color activeColor;
  final String emptyMessage;

  const BiCalendarHeatmap({
    super.key,
    required this.eventDates,
    this.activeColor = SportEnergyColors.lime,
    this.emptyMessage = 'Aucune activité datée sur les 28 derniers jours.',
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final Map<String, int> counts = {};

    for (final d in eventDates) {
      final key = '${d.year}-${d.month}-${d.day}';
      counts[key] = (counts[key] ?? 0) + 1;
    }

    if (counts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            emptyMessage,
            style: SportEnergyTextStyles.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    // 4 rows x 7 columns = 28 days ending today
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int week = 3; week >= 0; week--)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: List.generate(7, (dayOffset) {
                final daysAgo = week * 7 + (6 - dayOffset);
                final day = today.subtract(Duration(days: daysAgo));
                final key = '${day.year}-${day.month}-${day.day}';
                final count = counts[key] ?? 0;
                final double alpha = count == 0
                    ? 0.0
                    : count == 1
                        ? 0.35
                        : count == 2
                            ? 0.65
                            : 0.95;

                return Expanded(
                  child: Tooltip(
                    message: '${day.day}/${day.month} : $count activité(s)',
                    child: Container(
                      height: 22,
                      margin: const EdgeInsets.symmetric(horizontal: 2.5),
                      decoration: BoxDecoration(
                        color: count == 0
                            ? SportEnergyColors.surfaceElevated
                            : activeColor.withValues(alpha: alpha),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: count > 0
                              ? activeColor.withValues(alpha: 0.5)
                              : SportEnergyColors.outline,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('Moins', style: SportEnergyTextStyles.caption.copyWith(fontSize: 10)),
            const SizedBox(width: 6),
            for (final a in [0.0, 0.35, 0.65, 0.95])
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: a == 0.0
                      ? SportEnergyColors.surfaceElevated
                      : activeColor.withValues(alpha: a),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            const SizedBox(width: 6),
            Text('Plus', style: SportEnergyTextStyles.caption.copyWith(fontSize: 10)),
          ],
        ),
      ],
    );
  }
}

/// Multi-axis Radar chart for athletic/nutritional profile balance.
class BiRadarProfileChart extends StatelessWidget {
  final List<String> axes;
  final List<double> values;
  final Color color;
  final String emptyMessage;

  const BiRadarProfileChart({
    super.key,
    required this.axes,
    required this.values,
    this.color = SportEnergyColors.lime,
    this.emptyMessage = 'Pas assez de données pour afficher le profil.',
  });

  @override
  Widget build(BuildContext context) {
    if (axes.length < 3 || values.length != axes.length) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Text(
            emptyMessage,
            style: SportEnergyTextStyles.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return SizedBox(
      height: 185,
      child: RadarChart(
        RadarChartData(
          radarShape: RadarShape.polygon,
          tickCount: 3,
          ticksTextStyle: const TextStyle(color: Colors.transparent, fontSize: 0),
          radarBorderData: const BorderSide(color: SportEnergyColors.outline),
          gridBorderData: BorderSide(
            color: SportEnergyColors.outline.withValues(alpha: 0.65),
            width: 1,
          ),
          tickBorderData: BorderSide(
            color: SportEnergyColors.outline.withValues(alpha: 0.45),
            width: 1,
          ),
          titleTextStyle: SportEnergyTextStyles.caption.copyWith(
            color: SportEnergyColors.textSecondary,
            fontSize: 11,
          ),
          getTitle: (index, _) => RadarChartTitle(text: axes[index]),
          dataSets: [
            RadarDataSet(
              fillColor: color.withValues(alpha: 0.2),
              borderColor: color,
              borderWidth: 2,
              entryRadius: 3,
              dataEntries: values.map((v) => RadarEntry(value: v)).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated Power BI Radial Progress Gauge with Lime-to-Emerald sweep.
class BiRadialGauge extends StatelessWidget {
  final double progress; // 0.0 .. 1.0
  final String valueLabel;
  final String subLabel;
  final double size;
  final Color startColor;
  final Color endColor;

  const BiRadialGauge({
    super.key,
    required this.progress,
    required this.valueLabel,
    required this.subLabel,
    this.size = 188,
    this.startColor = SportEnergyColors.emerald,
    this.endColor = SportEnergyColors.lime,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamped),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (context, animVal, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _RadialGaugePainter(
              progress: animVal,
              startColor: startColor,
              endColor: endColor,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    valueLabel,
                    style: SportEnergyTextStyles.kpiHero.copyWith(
                      color: SportEnergyColors.lime,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subLabel,
                    style: SportEnergyTextStyles.bodyMuted.copyWith(
                      fontSize: size < 130 ? 10 : null,
                    ),
                    maxLines: 1,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RadialGaugePainter extends CustomPainter {
  final double progress;
  final Color startColor;
  final Color endColor;

  _RadialGaugePainter({
    required this.progress,
    required this.startColor,
    required this.endColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 18) / 2;
    const startAngle = math.pi * 0.75;
    const sweepTotal = math.pi * 1.5;

    final trackPaint = Paint()
      ..color = SportEnergyColors.surfaceElevated
      ..strokeWidth = 14
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepTotal,
      false,
      trackPaint,
    );

    if (progress > 0.005) {
      final rect = Rect.fromCircle(center: center, radius: radius);
      final sweep = sweepTotal * progress;
      final fgPaint = Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + sweepTotal,
          colors: [startColor, endColor],
        ).createShader(rect)
        ..strokeWidth = 14
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle, sweep, false, fgPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadialGaugePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Multi-series Stacked Bar Chart for Power BI category composition.
class BiStackedBarChart extends StatelessWidget {
  final List<String> labels;
  final List<List<double>> segments; // per bar: [s1, s2, ...]
  final List<Color> colors;
  final List<String> legendNames;

  const BiStackedBarChart({
    super.key,
    required this.labels,
    required this.segments,
    this.colors = const [
      SportEnergyColors.lime,
      SportEnergyColors.emerald,
      SportEnergyColors.warning,
    ],
    this.legendNames = const [],
  });

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || segments.isEmpty) {
      return const Center(
        child: Text(
          'Aucune donnée empilée disponible.',
          style: SportEnergyTextStyles.bodyMuted,
        ),
      );
    }

    final totals = segments
        .map((s) => s.fold<double>(0, (sum, v) => sum + v))
        .toList();
    final maxY = totals.reduce((a, b) => a > b ? a : b).clamp(1.0, double.infinity);

    return Column(
      children: [
        if (legendNames.isNotEmpty) ...[
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (int i = 0; i < legendNames.length; i++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: colors[i % colors.length],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(legendNames[i], style: SportEnergyTextStyles.caption),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
        ],
        Expanded(
          child: BarChart(
            BarChartData(
              maxY: maxY * 1.2,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: SportEnergyColors.outline.withValues(alpha: 0.5),
                  strokeWidth: 1,
                  dashArray: const [4, 4],
                ),
              ),
              borderData: FlBorderData(
                show: true,
                border: const Border(
                  bottom: BorderSide(color: SportEnergyColors.outline),
                ),
              ),
              titlesData: FlTitlesData(
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    getTitlesWidget: (val, _) => Text(
                      val.toStringAsFixed(0),
                      style: SportEnergyTextStyles.caption.copyWith(fontSize: 10),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 26,
                    getTitlesWidget: (val, meta) {
                      final idx = val.toInt();
                      if (idx < 0 || idx >= labels.length) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        axisSide: meta.axisSide,
                        child: Text(
                          labels[idx],
                          style: SportEnergyTextStyles.caption.copyWith(fontSize: 10),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (int i = 0; i < segments.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: totals[i],
                        width: 18,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                        rodStackItems: [
                          for (int j = 0, acc = 0; j < segments[i].length; j++)
                            () {
                              final from = acc.toDouble();
                              final to = from + segments[i][j];
                              acc = to.round();
                              return BarChartRodStackItem(
                                from,
                                to,
                                colors[j % colors.length],
                              );
                            }(),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Data point for Power BI Scatter Plot visualizations.
class BiScatterPoint {
  final double x;
  final double y;
  final String label;
  final Color color;
  final double radius;

  const BiScatterPoint({
    required this.x,
    required this.y,
    required this.label,
    this.color = SportEnergyColors.lime,
    this.radius = 6,
  });
}

/// Interactive Power BI Scatter Plot for multi-variable correlation (e.g. Duration vs Volume).
class BiScatterPlotChart extends StatelessWidget {
  final List<BiScatterPoint> points;
  final String xUnit;
  final String yUnit;
  final String emptyMessage;

  static double _scatterAxisStep(double maxValue) {
    if (maxValue <= 0) return 1;
    final raw = maxValue / 4;
    final magnitude =
        math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final normalized = raw / magnitude;
    final nice = normalized <= 1
        ? 1.0
        : normalized <= 2
            ? 2.0
            : normalized <= 2.5
                ? 2.5
                : normalized <= 5
                    ? 5.0
                    : 10.0;
    return nice * magnitude;
  }

  const BiScatterPlotChart({
    super.key,
    required this.points,
    this.xUnit = '',
    this.yUnit = '',
    this.emptyMessage = 'Aucun point disponible.',
  });

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(
            emptyMessage,
            style: SportEnergyTextStyles.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final rawMaxX = points.map((p) => p.x).reduce(math.max).clamp(1.0, double.infinity);
    final rawMaxY = points.map((p) => p.y).reduce(math.max).clamp(1.0, double.infinity);
    final xStep = _scatterAxisStep(rawMaxX * 1.15);
    final yStep = _scatterAxisStep(rawMaxY * 1.15);
    final maxX = (rawMaxX * 1.15 / xStep).ceil() * xStep;
    final maxY = (rawMaxY * 1.15 / yStep).ceil() * yStep;

    String label(double v) => v == v.roundToDouble()
        ? v.toStringAsFixed(0)
        : v.toStringAsFixed(1);

    Widget axisLabel(double v, double step) {
      final steps = v / step;
      if ((steps - steps.round()).abs() > 0.001) return const SizedBox.shrink();
      return Text(
        label(v),
        style: SportEnergyTextStyles.caption.copyWith(fontSize: 10),
      );
    }

    return ScatterChart(
      ScatterChartData(
        minX: 0,
        maxX: maxX,
        minY: 0,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          getDrawingHorizontalLine: (_) => FlLine(
            color: SportEnergyColors.outline.withValues(alpha: 0.45),
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
          getDrawingVerticalLine: (_) => FlLine(
            color: SportEnergyColors.outline.withValues(alpha: 0.45),
            strokeWidth: 1,
            dashArray: const [4, 4],
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: const Border(
            bottom: BorderSide(color: SportEnergyColors.outline),
            left: BorderSide(color: SportEnergyColors.outline),
          ),
        ),
        scatterTouchData: ScatterTouchData(
          enabled: true,
          touchTooltipData: ScatterTouchTooltipData(
            getTooltipColor: (_) => SportEnergyColors.surfaceElevated,
            getTooltipItems: (spot) {
              final matched = points.firstWhere(
                (p) => (p.x - spot.x).abs() < 0.01 && (p.y - spot.y).abs() < 0.01,
                orElse: () => BiScatterPoint(x: spot.x, y: spot.y, label: ''),
              );
              final xSuf = xUnit.isEmpty ? '' : ' $xUnit';
              final ySuf = yUnit.isEmpty ? '' : ' $yUnit';
              return ScatterTooltipItem(
                '${matched.label}\n${spot.x.toStringAsFixed(0)}$xSuf · ${spot.y.toStringAsFixed(0)}$ySuf',
                textStyle: TextStyle(
                  fontFamily: SportEnergyTextStyles.displayFont,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: matched.color,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              interval: yStep,
              getTitlesWidget: (v, _) => axisLabel(v, yStep),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: xStep,
              getTitlesWidget: (v, _) => axisLabel(v, xStep),
            ),
          ),
        ),
        scatterSpots: points
            .map(
              (p) => ScatterSpot(
                p.x,
                p.y,
                dotPainter: FlDotCirclePainter(
                  radius: p.radius,
                  color: p.color.withValues(alpha: 0.85),
                  strokeWidth: 1.5,
                  strokeColor: SportEnergyColors.background,
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

/// Power BI style dark tabular matrix for exact values and detailed comparison.
class BiDataTableCard extends StatelessWidget {
  final String title;
  final List<String> columns;
  final List<List<String>> rows;

  const BiDataTableCard({
    super.key,
    required this.title,
    required this.columns,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return BiChartCard(
      title: title,
      subtitle: '${rows.length} ligne(s)',
      child: rows.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Aucune donnée tabulaire disponible.',
                  style: SportEnergyTextStyles.bodyMuted,
                ),
              ),
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowHeight: 36,
                dataRowMinHeight: 36,
                dataRowMaxHeight: 44,
                columnSpacing: 18,
                headingTextStyle: SportEnergyTextStyles.label.copyWith(
                  color: SportEnergyColors.lime,
                ),
                dataTextStyle: SportEnergyTextStyles.body.copyWith(
                  fontSize: 12.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                columns: columns
                    .map((c) => DataColumn(label: Text(c)))
                    .toList(),
                rows: rows
                    .map(
                      (r) => DataRow(
                        cells: r.map((cell) => DataCell(Text(cell))).toList(),
                      ),
                    )
                    .toList(),
              ),
            ),
    );
  }
}
