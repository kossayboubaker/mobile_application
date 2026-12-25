import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import 'sport_bi_charts.dart';

double _niceInterval(double maxY) {
  if (maxY <= 0) return 1;
  final raw = maxY / 4;
  final magnitude = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final normalized = raw / magnitude;
  final nice = normalized <= 1
      ? 1.0
      : normalized <= 2
          ? 2.0
          : normalized <= 5
              ? 5.0
              : 10.0;
  return nice * magnitude;
}

/// Grouped bar chart for period/category comparisons (multiple series side by side).
class BiGroupedBarChart extends StatelessWidget {
  final List<String> labels;
  final List<String> seriesNames;
  final List<List<double>> values;
  final List<Color> colors;
  final String unitSuffix;
  final String emptyMessage;

  const BiGroupedBarChart({
    super.key,
    required this.labels,
    required this.seriesNames,
    required this.values,
    this.colors = const [
      SportEnergyColors.lime,
      SportEnergyColors.info,
      SportEnergyColors.violet,
      SportEnergyColors.warning,
    ],
    this.unitSuffix = '',
    this.emptyMessage = 'Aucune donnée groupée disponible.',
  });

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || values.isEmpty || values.every((s) => s.every((v) => v == 0))) {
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

    double maxValue = 0;
    for (final series in values) {
      for (final value in series) {
        if (value > maxValue) maxValue = value;
      }
    }
    final chartMaxY = math.max(1.0, maxValue * 1.22);
    final axisInterval = _niceInterval(chartMaxY);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            for (int i = 0; i < seriesNames.length; i++)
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
                  Text(
                    seriesNames[i],
                    style: SportEnergyTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 190,
          child: BarChart(
            BarChartData(
              maxY: chartMaxY,
              alignment: BarChartAlignment.spaceAround,
              barGroups: [
                for (int groupIndex = 0; groupIndex < labels.length; groupIndex++)
                  BarChartGroupData(
                    x: groupIndex,
                    barsSpace: 3,
                    barRods: [
                      for (int seriesIndex = 0; seriesIndex < values.length; seriesIndex++)
                        BarChartRodData(
                          toY: groupIndex < values[seriesIndex].length
                              ? values[seriesIndex][groupIndex]
                              : 0,
                          width: math.max(5, 22 / math.max(1, values.length)),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                          color: colors[seriesIndex % colors.length],
                        ),
                    ],
                  ),
              ],
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => SportEnergyColors.surfaceElevated,
                  tooltipRoundedRadius: 10,
                  getTooltipItem: (group, _, rod, __) {
                    final seriesIndex = group.barRods.indexOf(rod);
                    final name = seriesIndex >= 0 && seriesIndex < seriesNames.length
                        ? seriesNames[seriesIndex]
                        : '';
                    final suffix = unitSuffix.isEmpty ? '' : ' $unitSuffix';
                    return BarTooltipItem(
                      '${labels[group.x]}\n$name : ${rod.toY.toStringAsFixed(0)}$suffix',
                      TextStyle(
                        fontFamily: SportEnergyTextStyles.displayFont,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: colors[seriesIndex % colors.length],
                      ),
                    );
                  },
                ),
              ),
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
                border: const Border(bottom: BorderSide(color: SportEnergyColors.outline)),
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
                    reservedSize: 26,
                    getTitlesWidget: (val, meta) {
                      final idx = val.toInt();
                      if (idx < 0 || idx >= labels.length) {
                        return const SizedBox.shrink();
                      }
                      final raw = labels[idx];
                      final short = raw.length > 8 ? '${raw.substring(0, 7)}…' : raw;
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
            ),
          ),
        ),
      ],
    );
  }
}

/// Funnel / conversion chart for sequential stages.
class BiFunnelChart extends StatefulWidget {
  final List<BiCategoryValue> stages;
  final String unitSuffix;
  final String emptyMessage;

  const BiFunnelChart({
    super.key,
    required this.stages,
    this.unitSuffix = '',
    this.emptyMessage = 'Aucune étape disponible.',
  });

  @override
  State<BiFunnelChart> createState() => _BiFunnelChartState();
}

class _BiFunnelChartState extends State<BiFunnelChart> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.stages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(
            widget.emptyMessage,
            style: SportEnergyTextStyles.bodyMuted,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final maxValue =
        widget.stages.map((s) => s.value).reduce(math.max).clamp(1e-9, double.infinity);
    final selected =
        _selectedIndex != null && _selectedIndex! < widget.stages.length
            ? widget.stages[_selectedIndex!]
            : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < widget.stages.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () =>
                  setState(() => _selectedIndex = _selectedIndex == i ? null : i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: _selectedIndex == i
                      ? widget.stages[i].color.withValues(alpha: 0.18)
                      : SportEnergyColors.surfaceElevated.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _selectedIndex == i
                        ? widget.stages[i].color
                        : SportEnergyColors.outline.withValues(alpha: 0.6),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.stages[i].label,
                            style: SportEnergyTextStyles.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${widget.stages[i].value.toStringAsFixed(widget.stages[i].value == widget.stages[i].value.roundToDouble() ? 0 : 1)} ${widget.unitSuffix}',
                          style: SportEnergyTextStyles.label.copyWith(
                            color: widget.stages[i].color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final fraction =
                            (widget.stages[i].value / maxValue).clamp(0.04, 1.0);
                        return Stack(
                          children: [
                            Container(
                              height: 12,
                              decoration: BoxDecoration(
                                color: SportEnergyColors.outline.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            Container(
                              height: 12,
                              width: constraints.maxWidth * fraction,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    widget.stages[i].color,
                                    widget.stages[i].color.withValues(alpha: 0.55),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    if (i > 0 && widget.stages[i - 1].value > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        '↳ ${((widget.stages[i].value / widget.stages[i - 1].value) * 100).toStringAsFixed(0)} % de l’étape précédente',
                        style: SportEnergyTextStyles.caption.copyWith(fontSize: 10.5),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        if (selected != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${selected.label} sélectionné — ${selected.value.toStringAsFixed(0)} ${widget.unitSuffix}. Touchez à nouveau pour masquer.',
              style: SportEnergyTextStyles.caption,
            ),
          ),
      ],
    );
  }
}

/// Waterfall chart for explaining a total through its contributions.
class BiWaterfallChart extends StatelessWidget {
  final List<BiCategoryValue> deltas;
  final String totalLabel;
  final String unitSuffix;
  final String emptyMessage;

  const BiWaterfallChart({
    super.key,
    required this.deltas,
    this.totalLabel = 'Total',
    this.unitSuffix = '',
    this.emptyMessage = 'Aucune variation à décomposer.',
  });

  @override
  Widget build(BuildContext context) {
    if (deltas.isEmpty) {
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

    final total = deltas.fold<double>(0, (sum, item) => sum + item.value);
    final entries = <({String label, double fromY, double toY, Color color, double value})>[];
    double cursor = 0;
    for (final delta in deltas) {
      final start = cursor;
      final end = cursor + delta.value;
      entries.add((
        label: delta.label,
        fromY: math.min(start, end),
        toY: math.max(start, end),
        color: delta.color,
        value: delta.value,
      ));
      cursor = end;
    }
    entries.add((
      label: totalLabel,
      fromY: 0,
      toY: total.abs(),
      color: SportEnergyColors.emerald,
      value: total,
    ));

    double maxY = 0;
    for (final entry in entries) {
      if (entry.toY > maxY) maxY = entry.toY;
      if (entry.fromY > maxY) maxY = entry.fromY;
    }
    final chartMaxY = math.max(1.0, maxY * 1.25);
    final axisInterval = _niceInterval(chartMaxY);

    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: chartMaxY,
          alignment: BarChartAlignment.spaceAround,
          barGroups: [
            for (int i = 0; i < entries.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    fromY: entries[i].fromY,
                    toY: entries[i].toY,
                    width: 20,
                    borderRadius: BorderRadius.circular(5),
                    color: entries[i].color,
                  ),
                ],
              ),
          ],
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => SportEnergyColors.surfaceElevated,
              tooltipRoundedRadius: 10,
              getTooltipItem: (group, _, rod, __) {
                final entry = entries[group.x];
                final suffix = unitSuffix.isEmpty ? '' : ' $unitSuffix';
                return BarTooltipItem(
                  '${entry.label}\n${entry.value >= 0 ? '+' : ''}${entry.value.toStringAsFixed(0)}$suffix',
                  TextStyle(
                    fontFamily: SportEnergyTextStyles.displayFont,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: entry.color,
                  ),
                );
              },
            ),
          ),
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
            border: const Border(bottom: BorderSide(color: SportEnergyColors.outline)),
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
                  if (idx < 0 || idx >= entries.length) return const SizedBox.shrink();
                  final raw = entries[idx].label;
                  final short = raw.length > 8 ? '${raw.substring(0, 7)}…' : raw;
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
        ),
      ),
    );
  }
}
