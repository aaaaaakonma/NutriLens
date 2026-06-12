import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/nutrition_store.dart';

const Color emerald = Color(0xFF10B981);
const Color slateGrey = Color(0xFF64748B);

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('Nutrition Reports', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Theme.of(context).textTheme.bodyMedium!.color!,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: emerald,
          indicatorWeight: 3,
          labelColor: emerald,
          unselectedLabelColor: slateGrey,
          labelStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          tabs: [
            Tab(text: '7-Day Weekly'),
            Tab(text: '30-Day Monthly'),
          ],
        ),
      ),
      body: Consumer<NutritionStore>(
        builder: (context, store, child) {
          if (!store.initialized) {
            return Center(child: CircularProgressIndicator(color: emerald));
          }

          return TabBarView(
            controller: _tabController,
            children: [_buildWeeklyTab(store), _buildMonthlyTab(store)],
          );
        },
      ),
    );
  }

  // BUILD WEEKLY TAB
  Widget _buildWeeklyTab(NutritionStore store) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Generate last 7 days (including today)
    final List<DateTime> days = List.generate(7, (index) {
      return today.subtract(Duration(days: 6 - index));
    });

    final List<DailySummary> summaries = days.map((day) {
      final entries = store.getEntriesForDay(day);
      double p = store.totalProteinForEntries(entries);
      double f = store.totalFatForEntries(entries);
      double c = store.totalCarbsForEntries(entries);
      double fiber = store.totalFiberForEntries(entries);
      double iron = store.totalIronForEntries(entries);
      double sodium = store.totalSodiumForEntries(entries);
      double calcium = store.totalCalciumForEntries(entries);
      double potassium = store.totalPotassiumForEntries(entries);
      return DailySummary(
        date: day,
        protein: p,
        fat: f,
        carbs: c,
        fiber: fiber,
        iron: iron,
        sodium: sodium,
        calcium: calcium,
        potassium: potassium,
      );
    }).toList();

    // Check if we have any logs in the last 7 days
    final bool hasData = summaries.any((s) => s.calories > 0);

    if (!hasData) {
      return _buildEmptyState(
        'No nutritional data logged for the last 7 days.',
      );
    }

    // Averages
    double totalCalories = 0;
    double totalProtein = 0;
    double totalFat = 0;
    double totalCarbs = 0;
    double totalFiber = 0;
    double totalIron = 0;
    double totalSodium = 0;
    double totalCalcium = 0;
    double totalPotassium = 0;
    int loggedDaysCount = 0;

    for (var s in summaries) {
      if (s.calories > 0) {
        totalCalories += s.calories;
        totalProtein += s.protein;
        totalFat += s.fat;
        totalCarbs += s.carbs;
        totalFiber += s.fiber;
        totalIron += s.iron;
        totalSodium += s.sodium;
        totalCalcium += s.calcium;
        totalPotassium += s.potassium;
        loggedDaysCount++;
      }
    }

    final double avgCal = loggedDaysCount > 0 ? totalCalories / 7 : 0.0;
    final double avgProtein = loggedDaysCount > 0 ? totalProtein / 7 : 0.0;
    final double avgFat = loggedDaysCount > 0 ? totalFat / 7 : 0.0;
    final double avgCarbs = loggedDaysCount > 0 ? totalCarbs / 7 : 0.0;
    final double avgFiber = loggedDaysCount > 0 ? totalFiber / 7 : 0.0;
    final double avgIron = loggedDaysCount > 0 ? totalIron / 7 : 0.0;
    final double avgSodium = loggedDaysCount > 0 ? totalSodium / 7 : 0.0;
    final double avgCalcium = loggedDaysCount > 0 ? totalCalcium / 7 : 0.0;
    final double avgPotassium = loggedDaysCount > 0 ? totalPotassium / 7 : 0.0;

    final targetProfile = store.userProfile;
    final double targetCal =
        (targetProfile.targetProtein * 4) +
        (targetProfile.targetFat * 9) +
        (targetProfile.targetCarbs * 4);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Stacked Bar Chart Card
            _buildChartCard(
              title: 'Daily Calorie Intake (Stacked Macros)',
              subtitle: 'Protein (Blue) • Fat (Amber) • Carbs (Red)',
              chart: SizedBox(
                height: 220,
                child: _buildWeeklyBarChart(summaries),
              ),
            ),
            SizedBox(height: 20),

            // Average Metrics Cards
            Row(
              children: [
                Expanded(
                  child: _buildMetricMiniCard(
                    title: 'Avg Calories',
                    value: '${avgCal.toStringAsFixed(0)} kcal',
                    subtitle: 'Goal: ${targetCal.toStringAsFixed(0)}',
                    color: emerald,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: _buildMetricMiniCard(
                    title: 'Active Days',
                    value: '$loggedDaysCount / 7 days',
                    subtitle: 'Logged entries',
                    color: Colors.lightBlue,
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),

            // Macro split distribution (Pie Chart) & Details
            _buildSectionHeader('Weekly Nutrient Balance'),
            SizedBox(height: 12),
            _buildCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 110,
                        height: 110,
                        child: _buildMacroPieChart(
                          avgProtein,
                          avgFat,
                          avgCarbs,
                        ),
                      ),
                      SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildMacroDetailRow(
                              'Protein',
                              avgProtein,
                              targetProfile.targetProtein,
                              Colors.blueAccent,
                            ),
                            SizedBox(height: 10),
                            _buildMacroDetailRow(
                              'Fat',
                              avgFat,
                              targetProfile.targetFat,
                              Colors.amber,
                            ),
                            SizedBox(height: 10),
                            _buildMacroDetailRow(
                              'Carbs',
                              avgCarbs,
                              targetProfile.targetCarbs,
                              Colors.redAccent,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            _buildSectionHeader('Weekly Micronutrient Average'),
            SizedBox(height: 12),
            _buildCard(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildMicroDetailRow('Dietary Fiber', avgFiber, 30.0, const Color(0xFF10B981), 'g'),
                    const SizedBox(height: 12),
                    _buildMicroDetailRow('Iron', avgIron, 12.0, const Color(0xFFEC4899), 'mg'),
                    const SizedBox(height: 12),
                    _buildMicroDetailRow('Calcium', avgCalcium, 1000.0, const Color(0xFF6366F1), 'mg'),
                    const SizedBox(height: 12),
                    _buildMicroDetailRow('Potassium', avgPotassium, 3500.0, const Color(0xFF8B5CF6), 'mg'),
                    const SizedBox(height: 12),
                    _buildMicroDetailRow('Sodium', avgSodium, 2300.0, const Color(0xFFF59E0B), 'mg'),
                  ],
                ),
              ),
            ),
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // BUILD MONTHLY TAB
  Widget _buildMonthlyTab(NutritionStore store) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Generate last 30 days (including today)
    final List<DateTime> days = List.generate(30, (index) {
      return today.subtract(Duration(days: 29 - index));
    });

    final List<DailySummary> summaries = days.map((day) {
      final entries = store.getEntriesForDay(day);
      double p = store.totalProteinForEntries(entries);
      double f = store.totalFatForEntries(entries);
      double c = store.totalCarbsForEntries(entries);
      double fiber = store.totalFiberForEntries(entries);
      double iron = store.totalIronForEntries(entries);
      double sodium = store.totalSodiumForEntries(entries);
      double calcium = store.totalCalciumForEntries(entries);
      double potassium = store.totalPotassiumForEntries(entries);
      return DailySummary(
        date: day,
        protein: p,
        fat: f,
        carbs: c,
        fiber: fiber,
        iron: iron,
        sodium: sodium,
        calcium: calcium,
        potassium: potassium,
      );
    }).toList();

    // Check if we have any logs in the last 30 days
    final bool hasData = summaries.any((s) => s.calories > 0);

    if (!hasData) {
      return _buildEmptyState(
        'No nutritional data logged for the last 30 days.',
      );
    }

    // Averages
    double totalCalories = 0;
    double totalProtein = 0;
    double totalFat = 0;
    double totalCarbs = 0;
    double totalFiber = 0;
    double totalIron = 0;
    double totalSodium = 0;
    double totalCalcium = 0;
    double totalPotassium = 0;
    int loggedDaysCount = 0;

    for (var s in summaries) {
      if (s.calories > 0) {
        totalCalories += s.calories;
        totalProtein += s.protein;
        totalFat += s.fat;
        totalCarbs += s.carbs;
        totalFiber += s.fiber;
        totalIron += s.iron;
        totalSodium += s.sodium;
        totalCalcium += s.calcium;
        totalPotassium += s.potassium;
        loggedDaysCount++;
      }
    }

    final double avgCal = loggedDaysCount > 0 ? totalCalories / 30 : 0.0;
    final double avgProtein = loggedDaysCount > 0 ? totalProtein / 30 : 0.0;
    final double avgFat = loggedDaysCount > 0 ? totalFat / 30 : 0.0;
    final double avgCarbs = loggedDaysCount > 0 ? totalCarbs / 30 : 0.0;
    final double avgFiber = loggedDaysCount > 0 ? totalFiber / 30 : 0.0;
    final double avgIron = loggedDaysCount > 0 ? totalIron / 30 : 0.0;
    final double avgSodium = loggedDaysCount > 0 ? totalSodium / 30 : 0.0;
    final double avgCalcium = loggedDaysCount > 0 ? totalCalcium / 30 : 0.0;
    final double avgPotassium = loggedDaysCount > 0 ? totalPotassium / 30 : 0.0;

    final targetProfile = store.userProfile;
    final double targetCal =
        (targetProfile.targetProtein * 4) +
        (targetProfile.targetFat * 9) +
        (targetProfile.targetCarbs * 4);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Line Chart Card
            _buildChartCard(
              title: '30-Day Daily Calorie Trend',
              subtitle: 'Smooth trend of daily calorie intake',
              chart: SizedBox(
                height: 220,
                child: _buildMonthlyLineChart(summaries, targetCal),
              ),
            ),
            SizedBox(height: 20),

            // Average Metrics Cards
            Row(
              children: [
                Expanded(
                  child: _buildMetricMiniCard(
                    title: 'Daily Avg Calories',
                    value: '${avgCal.toStringAsFixed(0)} kcal',
                    subtitle: 'Goal: ${targetCal.toStringAsFixed(0)}',
                    color: emerald,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: _buildMetricMiniCard(
                    title: 'Days Active',
                    value: '$loggedDaysCount / 30 days',
                    subtitle: 'Tracking consistency',
                    color: Colors.lightBlue,
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),

            // Monthly Nutrient Balance
            _buildSectionHeader('Monthly Nutrient Balance'),
            SizedBox(height: 12),
            _buildCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 110,
                        height: 110,
                        child: _buildMacroPieChart(
                          avgProtein,
                          avgFat,
                          avgCarbs,
                        ),
                      ),
                      SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildMacroDetailRow(
                              'Protein',
                              avgProtein,
                              targetProfile.targetProtein,
                              Colors.blueAccent,
                            ),
                            SizedBox(height: 10),
                            _buildMacroDetailRow(
                              'Fat',
                              avgFat,
                              targetProfile.targetFat,
                              Colors.amber,
                            ),
                            SizedBox(height: 10),
                            _buildMacroDetailRow(
                              'Carbs',
                              avgCarbs,
                              targetProfile.targetCarbs,
                              Colors.redAccent,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            _buildSectionHeader('Monthly Micronutrient Average'),
            SizedBox(height: 12),
            _buildCard(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildMicroDetailRow('Dietary Fiber', avgFiber, 30.0, const Color(0xFF10B981), 'g'),
                    const SizedBox(height: 12),
                    _buildMicroDetailRow('Iron', avgIron, 12.0, const Color(0xFFEC4899), 'mg'),
                    const SizedBox(height: 12),
                    _buildMicroDetailRow('Calcium', avgCalcium, 1000.0, const Color(0xFF6366F1), 'mg'),
                    const SizedBox(height: 12),
                    _buildMicroDetailRow('Potassium', avgPotassium, 3500.0, const Color(0xFF8B5CF6), 'mg'),
                    const SizedBox(height: 12),
                    _buildMicroDetailRow('Sodium', avgSodium, 2300.0, const Color(0xFFF59E0B), 'mg'),
                  ],
                ),
              ),
            ),
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // WIDGET BUILDERS
  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.analytics_outlined, color: slateGrey, size: 64),
            SizedBox(height: 16),
            Text('No Report Data Available', style: TextStyle(
                color: Theme.of(context).textTheme.bodyMedium!.color!,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(color: slateGrey, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard({
    required String title,
    required String subtitle,
    required Widget chart,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Theme.of(
            context,
          ).textTheme.bodyMedium!.color!.withOpacity(0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Theme.of(context).textTheme.bodyMedium!.color!,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: slateGrey, fontSize: 11)),
          SizedBox(height: 24),
          chart,
        ],
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Theme.of(
            context,
          ).textTheme.bodyMedium!.color!.withOpacity(0.05),
        ),
      ),
      child: child,
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).textTheme.bodyMedium!.color!,
          fontSize: 16,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildMetricMiniCard({
    required String title,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(
            context,
          ).textTheme.bodyMedium!.color!.withOpacity(0.04),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: slateGrey,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: slateGrey, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildMacroDetailRow(
    String label,
    double consumed,
    double target,
    Color color,
  ) {
    final pct = target > 0 ? (consumed / target) * 100 : 0.0;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodyMedium!.color!,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${consumed.toStringAsFixed(0)}g / ${target.toStringAsFixed(0)}g',
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).textTheme.bodyMedium!.color!.withOpacity(0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              Stack(
                children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).textTheme.bodyMedium!.color!.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: (consumed / target).clamp(0.0, 1.0),
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(width: 12),
        Text(
          '${pct.toStringAsFixed(0)}%',
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildMicroDetailRow(
    String label,
    double consumed,
    double target,
    Color color,
    String unit,
  ) {
    final pct = target > 0 ? (consumed / target) * 100 : 0.0;
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodyMedium!.color!,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${consumed.toStringAsFixed(1)}$unit / ${target.toStringAsFixed(0)}$unit',
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(0.7),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Stack(
                children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '${pct.toStringAsFixed(0)}%',
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // CHARTS IMPLEMENTATION
  Widget _buildWeeklyBarChart(List<DailySummary> summaries) {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: _getMaxYWeekly(summaries),
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => Theme.of(context).colorScheme.surface,
            tooltipBorder: BorderSide(
              color: Theme.of(
                context,
              ).textTheme.bodyMedium!.color!.withOpacity(0.12),
            ),
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final summary = summaries[groupIndex];
              return BarTooltipItem(
                '${DateFormat('MMM d').format(summary.date)}\n'
                'Total: ${summary.calories.toStringAsFixed(0)} kcal\n'
                'P: ${summary.protein.toStringAsFixed(0)}g\n'
                'F: ${summary.fat.toStringAsFixed(0)}g\n'
                'C: ${summary.carbs.toStringAsFixed(0)}g',
                TextStyle(
                  color: Theme.of(context).textTheme.bodyMedium!.color!,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, meta) {
                if (value == 0) return SizedBox.shrink();
                return Text(
                  value.toStringAsFixed(0),
                  style: TextStyle(color: slateGrey, fontSize: 9),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                int index = value.toInt();
                if (index < 0 || index >= summaries.length) return Text('');
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    DateFormat(
                      'E',
                    ).format(summaries[index].date).substring(0, 1),
                    style: TextStyle(
                      color: slateGrey,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 500,
          getDrawingHorizontalLine: (value) => FlLine(
            color: Theme.of(
              context,
            ).textTheme.bodyMedium!.color!.withOpacity(0.03),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(summaries.length, (index) {
          final summary = summaries[index];
          // Stacked rods (in fl_chart, we can stack elements inside a single BarChartRodData using rodStackItems)
          final double calP = summary.protein * 4;
          final double calF = summary.fat * 9;
          final double calC = summary.carbs * 4;
          final double totalCal = calP + calF + calC;

          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: totalCal == 0 ? 50 : totalCal, // Minimum height for style
                width: 14,
                borderRadius: BorderRadius.circular(6),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: _getMaxYWeekly(summaries),
                  color: Theme.of(
                    context,
                  ).textTheme.bodyMedium!.color!.withOpacity(0.02),
                ),
                rodStackItems: totalCal == 0
                    ? []
                    : [
                        BarChartRodStackItem(0, calP, Colors.blueAccent),
                        BarChartRodStackItem(calP, calP + calF, Colors.amber),
                        BarChartRodStackItem(
                          calP + calF,
                          calP + calF + calC,
                          Colors.redAccent,
                        ),
                      ],
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildMonthlyLineChart(
    List<DailySummary> summaries,
    double targetCal,
  ) {
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: Theme.of(
              context,
            ).textTheme.bodyMedium!.color!.withOpacity(0.03),
            strokeWidth: 1,
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, meta) {
                if (value == 0) return SizedBox.shrink();
                return Text(
                  value.toStringAsFixed(0),
                  style: TextStyle(color: slateGrey, fontSize: 9),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: 6, // Show roughly 5 labels
              getTitlesWidget: (value, meta) {
                int index = value.toInt();
                if (index < 0 || index >= summaries.length) return Text('');
                if (index % 6 != 0 && index != summaries.length - 1)
                  return SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    DateFormat('d/M').format(summaries[index].date),
                    style: TextStyle(color: slateGrey, fontSize: 9),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: 29,
        minY: 0,
        maxY: _getMaxYMonthly(summaries, targetCal),
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => Theme.of(context).colorScheme.surface,
            tooltipBorder: BorderSide(
              color: Theme.of(
                context,
              ).textTheme.bodyMedium!.color!.withOpacity(0.12),
            ),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final summary = summaries[spot.x.toInt()];
                return LineTooltipItem(
                  '${DateFormat('MMM d').format(summary.date)}\n'
                  '${summary.calories.toStringAsFixed(0)} kcal',
                  TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium!.color!,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          // Intake line
          LineChartBarData(
            spots: List.generate(summaries.length, (index) {
              return FlSpot(index.toDouble(), summaries[index].calories);
            }),
            isCurved: true,
            color: emerald,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [emerald.withOpacity(0.2), emerald.withOpacity(0.0)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          // Target line (dashed line indicating the goal)
          LineChartBarData(
            spots: List.generate(summaries.length, (index) {
              return FlSpot(index.toDouble(), targetCal);
            }),
            isCurved: false,
            color: Colors.redAccent.withOpacity(0.35),
            barWidth: 1.5,
            dashArray: [5, 5],
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildMacroPieChart(double p, double f, double c) {
    final double calP = p * 4;
    final double calF = f * 9;
    final double calC = c * 4;
    final double total = calP + calF + calC;

    if (total == 0) {
      return PieChart(
        PieChartData(
          sections: [
            PieChartSectionData(
              color: Theme.of(context).dividerColor,
              value: 1,
              title: '',
              radius: 14,
            ),
          ],
        ),
      );
    }

    final double pctP = calP / total;
    final double pctF = calF / total;
    final double pctC = calC / total;

    return PieChart(
      PieChartData(
        sectionsSpace: 3,
        centerSpaceRadius: 24,
        sections: [
          PieChartSectionData(
            color: Colors.blueAccent,
            value: pctP,
            title: '${(pctP * 100).toStringAsFixed(0)}%',
            radius: 16,
            titleStyle: TextStyle(
              color: Theme.of(context).textTheme.bodyMedium!.color!,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          PieChartSectionData(
            color: Colors.amber,
            value: pctF,
            title: '${(pctF * 100).toStringAsFixed(0)}%',
            radius: 16,
            titleStyle: TextStyle(
              color: Theme.of(context).textTheme.bodyMedium!.color!,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
          PieChartSectionData(
            color: Colors.redAccent,
            value: pctC,
            title: '${(pctC * 100).toStringAsFixed(0)}%',
            radius: 16,
            titleStyle: TextStyle(
              color: Theme.of(context).textTheme.bodyMedium!.color!,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  double _getMaxYWeekly(List<DailySummary> summaries) {
    double max = 2000.0;
    for (var s in summaries) {
      if (s.calories > max) {
        max = s.calories;
      }
    }
    return max * 1.15; // Provide padding on top
  }

  double _getMaxYMonthly(List<DailySummary> summaries, double targetCal) {
    double max = targetCal > 2000.0 ? targetCal : 2000.0;
    for (var s in summaries) {
      if (s.calories > max) {
        max = s.calories;
      }
    }
    return max * 1.15;
  }
}

// HELPER DATA STRUCT
class DailySummary {
  final DateTime date;
  final double protein;
  final double fat;
  final double carbs;
  final double fiber;
  final double iron;
  final double sodium;
  final double calcium;
  final double potassium;

  DailySummary({
    required this.date,
    required this.protein,
    required this.fat,
    required this.carbs,
    this.fiber = 0.0,
    this.iron = 0.0,
    this.sodium = 0.0,
    this.calcium = 0.0,
    this.potassium = 0.0,
  });

  double get calories => (protein * 4) + (fat * 9) + (carbs * 4);
}
