import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ipon_tracker/core/utils/date_utils.dart';
import 'package:ipon_tracker/domain/entities/analytics_summary.dart';
import 'package:ipon_tracker/presentation/providers/app_providers.dart';
import 'package:ipon_tracker/presentation/widgets/async_views.dart';
import 'package:ipon_tracker/presentation/widgets/primary_scaffold.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  DateTime _from = DateTime.now().subtract(const Duration(days: 29));
  DateTime _to = DateTime.now();
  String? _goalId;

  @override
  Widget build(BuildContext context) {
    final goalsAsync = ref.watch(goalsStreamProvider);
    final activeGoal = ref.watch(activeGoalProvider);

    return PrimaryScaffold(
      title: 'Analytics',
      currentIndex: 3,
      body: goalsAsync.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(message: error.toString()),
        data: (goals) {
          if (goals.isEmpty) {
            return const Center(child: Text('Create a goal first.'));
          }

          if (!goals.any((goal) => goal.id == _goalId)) {
            _goalId = activeGoal?.id ?? goals.first.id;
          }
          final selectedGoalId = _goalId!;
          final summaryAsync = ref.watch(
            analyticsSummaryProvider(
              AnalyticsQuery(goalId: selectedGoalId, from: _from, to: _to),
            ),
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedGoalId,
                      items: goals
                          .map((goal) => DropdownMenuItem(value: goal.id, child: Text(goal.name)))
                          .toList(),
                      onChanged: (value) => setState(() => _goalId = value),
                      decoration: const InputDecoration(labelText: 'Goal'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _from,
                                firstDate: DateTime(2020),
                                lastDate: _to,
                              );
                              if (picked != null) {
                                setState(() => _from = normalizeDate(picked));
                              }
                            },
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text('From ${DateFormat.yMMMd().format(_from)}'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _to,
                                firstDate: _from,
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) {
                                setState(() => _to = normalizeDate(picked));
                              }
                            },
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text('To ${DateFormat.yMMMd().format(_to)}'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: summaryAsync.when(
                  loading: () => const LoadingView(),
                  error: (error, _) => ErrorView(message: error.toString()),
                  data: (summary) {
                    if (summary.dailyTrend.isEmpty &&
                        summary.weeklyTotals.isEmpty &&
                        summary.contributionBreakdown.isEmpty) {
                      return const Center(child: Text('No data for selected range.'));
                    }
                    return ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        _ChartCard(
                          title: 'Daily Saved (Line)',
                          child: SizedBox(height: 220, child: _buildLineChart(summary)),
                        ),
                        const SizedBox(height: 12),
                        _ChartCard(
                          title: 'Weekly Totals (Bar)',
                          child: SizedBox(height: 220, child: _buildBarChart(summary)),
                        ),
                        const SizedBox(height: 12),
                        _ChartCard(
                          title: 'Contributors (Pie)',
                          child: SizedBox(height: 240, child: _buildPieChart(summary)),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLineChart(AnalyticsSummary summary) {
    final data = summary.dailyTrend;
    if (data.isEmpty) {
      return const Center(child: Text('No line data'));
    }
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: true),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < data.length; i++) FlSpot(i.toDouble(), data[i].amount),
            ],
            color: const Color(0xFF0A7EA4),
            barWidth: 3,
            dotData: const FlDotData(show: false),
            isCurved: true,
          ),
        ],
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              interval: _intervalForMax(data.map((e) => e.amount).fold<double>(0, (p, n) => n > p ? n : p)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: (data.length / 5).clamp(1, 30).toDouble(),
              getTitlesWidget: (value, _) {
                final index = value.round();
                if (index < 0 || index >= data.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(DateFormat('MM/dd').format(data[index].date), style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBarChart(AnalyticsSummary summary) {
    final weeks = summary.weeklyTotals;
    if (weeks.isEmpty) {
      return const Center(child: Text('No bar data'));
    }
    final visible = weeks.length > 8 ? weeks.sublist(weeks.length - 8) : weeks;
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        gridData: const FlGridData(show: true),
        borderData: FlBorderData(show: false),
        barGroups: [
          for (var i = 0; i < visible.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: visible[i].total,
                  color: const Color(0xFF247A58),
                  width: 16,
                  borderRadius: BorderRadius.circular(6),
                ),
              ],
            ),
        ],
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 42)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                final index = value.round();
                if (index < 0 || index >= visible.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    visible[index].weekLabel.replaceAll(RegExp(r'^\d{4}-'), ''),
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPieChart(AnalyticsSummary summary) {
    final slices = summary.contributionBreakdown;
    if (slices.isEmpty) {
      return const Center(child: Text('No contributor data'));
    }

    final total = slices.fold<double>(0, (sum, item) => sum + item.amount);
    return Row(
      children: [
        Expanded(
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 30,
              sections: [
                for (var i = 0; i < slices.length; i++)
                  PieChartSectionData(
                    value: slices[i].amount,
                    color: _palette[i % _palette.length],
                    title: '${((slices[i].amount / total) * 100).toStringAsFixed(0)}%',
                    radius: 55,
                    titleStyle: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ListView.builder(
            itemCount: slices.length,
            itemBuilder: (_, index) {
              final item = slices[index];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: _palette[index % _palette.length],
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${item.contributor}: ${item.amount.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

double _intervalForMax(double maxValue) {
  if (maxValue <= 0) {
    return 10;
  }
  if (maxValue <= 50) {
    return 10;
  }
  if (maxValue <= 200) {
    return 25;
  }
  if (maxValue <= 500) {
    return 50;
  }
  return 100;
}

const _palette = <Color>[
  Color(0xFF0A7EA4),
  Color(0xFF247A58),
  Color(0xFFD97706),
  Color(0xFFB91C1C),
  Color(0xFF4F46E5),
  Color(0xFF0F766E),
];
