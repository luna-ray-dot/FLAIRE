import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/auth_provider.dart';
import '../../services/advanced_analytics_service.dart';
import '../../theme/app_theme.dart';

/// Performance Charts Card showing visual analytics
/// Displays weekly study time, accuracy trends, and XP progress
class PerformanceChartsCard extends StatefulWidget {
  const PerformanceChartsCard({super.key});

  @override
  State<PerformanceChartsCard> createState() => _PerformanceChartsCardState();
}

class _PerformanceChartsCardState extends State<PerformanceChartsCard> {
  final _analyticsService = AdvancedAnalyticsService();
  Map<String, dynamic>? _performanceData;
  bool _isLoading = true;
  String _selectedChart = 'study_time'; // 'study_time', 'accuracy', 'xp'

  @override
  void initState() {
    super.initState();
    _loadPerformanceData();
  }

  Future<void> _loadPerformanceData() async {
    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) return;

    try {
      final data = await _analyticsService.getDetailedPerformanceMetrics(
        userId: userId,
      );
      if (mounted) {
        setState(() {
          _performanceData = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppTheme.gradientText(
                'Performance Analytics',
                style: AppTheme.headline5.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 20),
                onPressed: _loadPerformanceData,
                color: AppTheme.primaryColor,
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingM),

          // Chart Type Selector
          _buildChartTypeSelector(),

          const SizedBox(height: AppTheme.spacingL),

          // Chart Display
          if (_isLoading)
            _buildLoadingState()
          else if (_performanceData == null)
            _buildErrorState()
          else
            _buildSelectedChart(),
        ],
      ),
    );
  }

  Widget _buildChartTypeSelector() {
    final options = [
      {'id': 'study_time', 'label': 'Study Time', 'icon': Icons.schedule},
      {'id': 'accuracy', 'label': 'Accuracy', 'icon': Icons.trending_up},
      {'id': 'xp', 'label': 'XP Progress', 'icon': Icons.star},
    ];

    return Row(
      children: options.map((option) {
        final isSelected = _selectedChart == option['id'];
        return Expanded(
          child: GestureDetector(
            onTap: () =>
                setState(() => _selectedChart = option['id'] as String),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingS,
                vertical: AppTheme.spacingS,
              ),
              decoration: BoxDecoration(
                gradient: isSelected ? AppTheme.primaryGradient : null,
                color: isSelected ? null : AppTheme.backgroundColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
                border: Border.all(
                  color: isSelected
                      ? Colors.transparent
                      : AppTheme.primaryColor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    option['icon'] as IconData,
                    size: 16,
                    color: isSelected ? Colors.white : AppTheme.primaryColor,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      option['label'] as String,
                      style: AppTheme.bodySmall.copyWith(
                        color:
                            isSelected ? Colors.white : AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSelectedChart() {
    switch (_selectedChart) {
      case 'study_time':
        return _buildStudyTimeChart();
      case 'accuracy':
        return _buildAccuracyChart();
      case 'xp':
        return _buildXPProgressChart();
      default:
        return _buildStudyTimeChart();
    }
  }

  Widget _buildStudyTimeChart() {
    final weeklyStudyTime =
        _performanceData?['weeklyStudyTime'] as Map<String, dynamic>?;

    // If no real data, show empty state
    if (weeklyStudyTime == null || weeklyStudyTime.isEmpty) {
      return _buildEmptyState('Start studying to see your weekly progress');
    }

    final studyData = <String, double>{};
    weeklyStudyTime.forEach((day, minutes) {
      studyData[day] = (minutes as num).toDouble();
    });

    // Ensure we have data for all 7 days
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    for (var day in days) {
      if (!studyData.containsKey(day)) {
        studyData[day] = 0.0;
      }
    }

    return SizedBox(
      height: 200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly Study Time',
            style: AppTheme.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: studyData.values.reduce((a, b) => a > b ? a : b) * 1.2,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final day = studyData.keys.elementAt(group.x.toInt());
                      return BarTooltipItem(
                        '$day\n${rod.toY.toInt()} min',
                        AppTheme.bodySmall.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final day = studyData.keys.elementAt(value.toInt());
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            day.substring(0, 1),
                            style: AppTheme.bodySmall,
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${value.toInt()}m',
                          style: AppTheme.bodySmall,
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 20,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey.withValues(alpha: 0.2),
                      strokeWidth: 1,
                    );
                  },
                ),
                barGroups: studyData.entries.map((entry) {
                  final index = studyData.keys.toList().indexOf(entry.key);
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: entry.value,
                        gradient: AppTheme.primaryGradient,
                        width: 16,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccuracyChart() {
    final topicMetrics =
        _performanceData?['topicMetrics'] as Map<String, dynamic>? ?? {};

    if (topicMetrics.isEmpty) {
      return _buildEmptyState('No accuracy data available yet');
    }

    final accuracyData = <String, double>{};
    topicMetrics.forEach((topic, data) {
      if (data is Map<String, dynamic>) {
        accuracyData[topic] = (data['accuracy'] ?? 0.0) * 100;
      }
    });

    return SizedBox(
      height: 200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Accuracy by Topic',
            style: AppTheme.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 20,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey.withValues(alpha: 0.2),
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= accuracyData.length) {
                          return const Text('');
                        }
                        final topic =
                            accuracyData.keys.elementAt(value.toInt());
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            topic.length > 8
                                ? '${topic.substring(0, 6)}..'
                                : topic,
                            style: AppTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${value.toInt()}%',
                          style: AppTheme.bodySmall,
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: (accuracyData.length - 1).toDouble(),
                minY: 0,
                maxY: 100,
                lineBarsData: [
                  LineChartBarData(
                    spots: accuracyData.entries.map((entry) {
                      final index =
                          accuracyData.keys.toList().indexOf(entry.key);
                      return FlSpot(index.toDouble(), entry.value);
                    }).toList(),
                    isCurved: true,
                    gradient: AppTheme.primaryGradient,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: Colors.white,
                          strokeWidth: 2,
                          strokeColor: AppTheme.primaryColor,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryColor.withValues(alpha: 0.3),
                          AppTheme.primaryColor.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final topic =
                            accuracyData.keys.elementAt(spot.x.toInt());
                        return LineTooltipItem(
                          '$topic\n${spot.y.toStringAsFixed(1)}%',
                          AppTheme.bodySmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildXPProgressChart() {
    final weeklyXP = _performanceData?['weeklyXP'] as Map<String, dynamic>?;

    // If no real data, show empty state
    if (weeklyXP == null || weeklyXP.isEmpty) {
      return _buildEmptyState('Start earning XP to see your progress');
    }

    final xpData = <String, double>{};
    weeklyXP.forEach((day, xp) {
      xpData[day] = (xp as num).toDouble();
    });

    // Ensure we have data for all 7 days
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    for (var day in days) {
      if (!xpData.containsKey(day)) {
        xpData[day] = 0.0;
      }
    }

    final maxXP = xpData.values.isNotEmpty
        ? xpData.values.reduce((a, b) => a > b ? a : b)
        : 100.0;

    return SizedBox(
      height: 200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'XP Progress (Last 7 Days)',
            style: AppTheme.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 50,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.grey.withValues(alpha: 0.2),
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final day = xpData.keys.elementAt(value.toInt());
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            day.substring(0, 1),
                            style: AppTheme.bodySmall,
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: AppTheme.bodySmall,
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: 6,
                minY: 0,
                maxY: maxXP * 1.2,
                lineBarsData: [
                  LineChartBarData(
                    spots: xpData.entries.map((entry) {
                      final index = xpData.keys.toList().indexOf(entry.key);
                      return FlSpot(index.toDouble(), entry.value);
                    }).toList(),
                    isCurved: true,
                    gradient: const LinearGradient(
                      colors: [
                        AppTheme.secondaryColor,
                        AppTheme.primaryColor,
                      ],
                    ),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: Colors.white,
                          strokeWidth: 2,
                          strokeColor: AppTheme.primaryColor,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryColor.withValues(alpha: 0.3),
                          AppTheme.primaryColor.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final day = xpData.keys.elementAt(spot.x.toInt());
                        return LineTooltipItem(
                          '$day\n${spot.y.toInt()} XP',
                          AppTheme.bodySmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const SizedBox(
      height: 200,
      child: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildErrorState() {
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'Unable to load performance data',
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            TextButton(
              onPressed: _loadPerformanceData,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 48,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              message,
              style: AppTheme.bodyMedium.copyWith(
                color: Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
