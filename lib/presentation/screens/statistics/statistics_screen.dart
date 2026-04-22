import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/app_provider.dart';
import '../../../core/theme/app_theme.dart';

class StatisticsScreen extends StatefulWidget {
  final void Function(int)? onNavigateToTab;
  const StatisticsScreen({super.key, this.onNavigateToTab});

  @override
  State<StatisticsScreen> createState() => StatisticsScreenState();
}

class StatisticsScreenState extends State<StatisticsScreen> {
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _activityData = [];
  int _favoriteCount = 0;
  bool _isLoading = true;
  bool _isWeekly = true;
  int _offset = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  void refresh() => _loadStats();

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final provider = context.read<AppProvider>();
      final stats = await provider.statsRepo.getOverallStats();
      final activity = await provider.statsRepo.getActivityData(
        isWeekly: _isWeekly, offset: _offset,
      );
      final favCount = await provider.statsRepo.getFavoriteCount();
      if (mounted) {
        setState(() {
          _stats = stats;
          _activityData = activity;
          _favoriteCount = favCount;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleView(bool isWeekly) async {
    setState(() { _isWeekly = isWeekly; _offset = 0; });
    await _loadStats();
  }

  Future<void> _changeOffset(int delta) async {
    final newOffset = _offset + delta;
    if (newOffset > 0) return;
    setState(() => _offset = newOffset);
    await _loadStats();
  }

  String _getPeriodLabel() {
    final now = DateTime.now();
    if (_isWeekly) {
      if (_offset == 0) return 'This Week';
      if (_offset == -1) return 'Last Week';
      final daysFromMonday = now.weekday - 1;
      final startOfCurrentWeek = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: daysFromMonday));
      final startOfWeek = startOfCurrentWeek.add(Duration(days: _offset * 7));
      final endOfWeek = startOfWeek.add(const Duration(days: 6));
      return '${DateFormat('MMM d').format(startOfWeek)} – ${DateFormat('MMM d').format(endOfWeek)}';
    } else {
      if (_offset == 0) return DateFormat('MMMM yyyy').format(now);
      final targetDate = DateTime(now.year, now.month + _offset, 1);
      return DateFormat('MMMM yyyy').format(targetDate);
    }
  }

  void _navigateToTab(int tabIndex) {
    widget.onNavigateToTab?.call(tabIndex);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<AppProvider>().isDarkTheme;
    final bg = isDark ? AppTheme.darkBg : AppTheme.lightBg;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: const Text('Statistics'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : RefreshIndicator(
              color: AppTheme.primary,
              onRefresh: _loadStats,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryRow(isDark),
                    const SizedBox(height: 24),
                    _buildActivityChart(isDark),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummaryRow(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.style_rounded,
                label: 'Total Cards',
                value: '${_stats['total_cards'] ?? 0}',
                color: AppTheme.primary,
                isDark: isDark,
                onTap: () => _navigateToTab(0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.check_circle_rounded,
                label: 'Studied',
                value: '${_stats['total_reviewed'] ?? 0}',
                color: AppTheme.success,
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.favorite_rounded,
                label: 'Favorites',
                value: '$_favoriteCount',
                color: AppTheme.danger,
                isDark: isDark,
                onTap: () => _navigateToTab(1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.layers_rounded,
                label: 'Decks',
                value: '${_stats['total_decks'] ?? 0}',
                color: const Color(0xFF8B5CF6),
                isDark: isDark,
                onTap: () => _navigateToTab(0),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActivityChart(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Study Activity',
                style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15,
                  color: isDark ? AppTheme.darkText : AppTheme.lightText,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    _ToggleChip(label: 'Weekly', selected: _isWeekly, isDark: isDark, onTap: () => _toggleView(true)),
                    _ToggleChip(label: 'Monthly', selected: !_isWeekly, isDark: isDark, onTap: () => _toggleView(false)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(icon: const Icon(Icons.chevron_left_rounded), color: AppTheme.primary, onPressed: () => _changeOffset(-1)),
              Expanded(
                child: Text(
                  _getPeriodLabel(),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: isDark ? AppTheme.darkText : AppTheme.lightText),
                ),
              ),
              IconButton(
                icon: Icon(Icons.chevron_right_rounded,
                    color: _offset < 0 ? AppTheme.primary : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder)),
                onPressed: _offset < 0 ? () => _changeOffset(1) : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_activityData.isEmpty)
            SizedBox(
              height: 160,
              child: Center(
                child: Text('No study data yet', style: TextStyle(color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
              ),
            )
          else
            _buildBarChart(isDark),
        ],
      ),
    );
  }

  Widget _buildBarChart(bool isDark) {
    final maxY = _activityData.map((d) => (d['count'] as int).toDouble()).fold(0.0, (a, b) => a > b ? a : b);
    final effectiveMax = maxY < 5 ? 5.0 : maxY * 1.2;

    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: effectiveMax,
          barGroups: List.generate(_activityData.length, (i) {
            final count = (_activityData[i]['count'] as int).toDouble();
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: count,
                  color: count > 0 ? AppTheme.primary : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                  width: _isWeekly ? 28 : 40,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                ),
              ],
            );
          }),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (val, meta) {
                  final idx = val.toInt();
                  if (idx < 0 || idx >= _activityData.length) return const SizedBox.shrink();
                  final date = _activityData[idx]['date'] as DateTime;
                  final label = _isWeekly
                      ? DateFormat('E').format(date)
                      : 'Wk ${_activityData[idx]['week'] ?? (idx + 1)}';
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(label, style: TextStyle(fontSize: 11, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true, drawVerticalLine: false,
            horizontalInterval: effectiveMax / 4,
            getDrawingHorizontalLine: (_) => FlLine(
              color: (isDark ? AppTheme.darkBorder : AppTheme.lightBorder).withValues(alpha: 0.5),
              strokeWidth: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _ToggleChip({required this.label, required this.selected, required this.isDark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
            color: selected ? Colors.white : (isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isDark;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: color, size: 20),
                ),
                if (onTap != null)
                  Icon(Icons.arrow_forward_ios_rounded, size: 14,
                      color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary),
              ],
            ),
            const SizedBox(height: 12),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? AppTheme.darkText : AppTheme.lightText)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 13, color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary)),
          ],
        ),
      ),
    );
  }
}
