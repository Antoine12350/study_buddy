import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../app/theme/app_theme.dart';

class AdminAnalyticsPage extends StatefulWidget {
  const AdminAnalyticsPage({super.key, required this.userEmail});

  final String userEmail;

  @override
  State<AdminAnalyticsPage> createState() => _AdminAnalyticsPageState();
}

class _AdminAnalyticsPageState extends State<AdminAnalyticsPage> {
  String _selectedPeriod = '7days';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isNarrow = width < 700;
        final chartHeight = width < 600 ? 220.0 : 350.0;

        return SingleChildScrollView(
          padding: EdgeInsets.all(isNarrow ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isNarrow) ...[
                Text(
                  'Analytics & Reports',
                  style: AppTypography.displayMedium.copyWith(
                    color: AppColors.deepGreen,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: AppColors.textTertiary.withValues(alpha: 0.3),
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButton<String>(
                    value: _selectedPeriod,
                    onChanged: (value) {
                      if (value != null)
                        setState(() => _selectedPeriod = value);
                    },
                    underline: const SizedBox(),
                    isExpanded: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: '7days',
                        child: Text(
                          'Last 7 Days',
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                      DropdownMenuItem(
                        value: '30days',
                        child: Text(
                          'Last 30 Days',
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                      DropdownMenuItem(
                        value: '90days',
                        child: Text(
                          'Last 90 Days',
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                      DropdownMenuItem(
                        value: '1year',
                        child: Text(
                          'Last 1 Year',
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Analytics & Reports',
                      style: AppTypography.displayMedium.copyWith(
                        color: AppColors.deepGreen,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: AppColors.textTertiary.withValues(alpha: 0.3),
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButton<String>(
                        value: _selectedPeriod,
                        onChanged: (value) {
                          if (value != null)
                            setState(() => _selectedPeriod = value);
                        },
                        underline: const SizedBox(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        items: [
                          DropdownMenuItem(
                            value: '7days',
                            child: Text(
                              'Last 7 Days',
                              style: AppTypography.bodyMedium,
                            ),
                          ),
                          DropdownMenuItem(
                            value: '30days',
                            child: Text(
                              'Last 30 Days',
                              style: AppTypography.bodyMedium,
                            ),
                          ),
                          DropdownMenuItem(
                            value: '90days',
                            child: Text(
                              'Last 90 Days',
                              style: AppTypography.bodyMedium,
                            ),
                          ),
                          DropdownMenuItem(
                            value: '1year',
                            child: Text(
                              'Last 1 Year',
                              style: AppTypography.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 32),
              // Key Metrics
              Text(
                'Key Metrics',
                style: AppTypography.headlineMedium.copyWith(
                  color: AppColors.deepGreen,
                ),
              ),
              const SizedBox(height: 20),
              FutureBuilder<Map<String, dynamic>>(
                future: _fetchMetrics(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    );
                  }

                  final metrics = snapshot.data ?? {};

                  return LayoutBuilder(
                    builder: (context, gridConstraints) {
                      final gridWidth = gridConstraints.maxWidth;
                      int crossAxisCount;
                      if (gridWidth < 600) {
                        crossAxisCount = 1;
                      } else if (gridWidth < 1000) {
                        crossAxisCount = 2;
                      } else if (gridWidth < 1400) {
                        crossAxisCount = 3;
                      } else {
                        crossAxisCount = 4;
                      }

                      return GridView.count(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 20,
                        mainAxisSpacing: 20,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _buildMetricCard(
                            title: 'Total Users',
                            value: '${metrics['userCount'] ?? 0}',
                            change: '+5%',
                            isPositive: true,
                            icon: Icons.person_add,
                            color: AppColors.deepGreen,
                          ),
                          _buildMetricCard(
                            title: 'Total Activities',
                            value: '${metrics['activityCount'] ?? 0}',
                            change: '+8.2%',
                            isPositive: true,
                            icon: Icons.login,
                            color: AppColors.teal,
                          ),
                          _buildMetricCard(
                            title: 'Active Rooms',
                            value: '${metrics['activeRooms'] ?? 0}',
                            change: '+5.3%',
                            isPositive: true,
                            icon: Icons.group,
                            color: const Color(0xFF2E7D32),
                          ),
                          _buildMetricCard(
                            title: 'Total Files',
                            value: '${metrics['fileCount'] ?? 0}',
                            change: '+15.7%',
                            isPositive: true,
                            icon: Icons.storage,
                            color: const Color(0xFF5E35B1),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 40),
              // Charts Section
              Text(
                'User Growth Trend',
                style: AppTypography.headlineMedium.copyWith(
                  color: AppColors.deepGreen,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                height: chartHeight,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.lightMint.withValues(alpha: 0.5),
                  ),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly User Registrations',
                      style: AppTypography.titleLarge.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Chart area: compute available height and render bars with labels
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, barConstraints) {
                          final barAreaHeight = barConstraints.maxHeight;
                          // normalized percent values for each month
                          final months = [
                            {'label': 'Jan', 'value': 45.0},
                            {'label': 'Feb', 'value': 65.0},
                            {'label': 'Mar', 'value': 50.0},
                            {'label': 'Apr', 'value': 85.0},
                            {'label': 'May', 'value': 75.0},
                            {'label': 'Jun', 'value': 95.0},
                          ];

                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8.0,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: months
                                    .map(
                                      (m) => _buildChartBar(
                                        m['label'] as String,
                                        m['value'] as double,
                                        barAreaHeight,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),
              // Activity Heatmap
              Text(
                'Engagement Heatmap',
                style: AppTypography.headlineMedium.copyWith(
                  color: AppColors.deepGreen,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.lightMint.withValues(alpha: 0.5),
                  ),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Activity by Day of Week',
                      style: AppTypography.titleLarge.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    LayoutBuilder(
                      builder: (context, heatConstraints) {
                        final heatWidth = heatConstraints.maxWidth;
                        const spacing = 8.0;
                        // Calculate an appropriate cell size for up to 7 columns
                        final rawSize = (heatWidth - spacing * 6) / 7;
                        final cellSize = rawSize.clamp(44.0, 80.0);

                        final days = [
                          'Mon',
                          'Tue',
                          'Wed',
                          'Thu',
                          'Fri',
                          'Sat',
                          'Sun',
                        ];

                        return Wrap(
                          spacing: spacing,
                          runSpacing: 12,
                          children: days
                              .map(
                                (day) => SizedBox(
                                  width: cellSize,
                                  child: Column(
                                    children: [
                                      Container(
                                        width: cellSize,
                                        height: cellSize,
                                        decoration: BoxDecoration(
                                          color: AppColors.deepGreen.withValues(
                                            alpha:
                                                (80 + (day.hashCode % 100)) /
                                                100,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Center(
                                        child: Text(
                                          day,
                                          style: AppTypography.labelSmall
                                              .copyWith(
                                                color: AppColors.textSecondary,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),
              // Top Rooms
              Text(
                'Top Performing Rooms',
                style: AppTypography.headlineMedium.copyWith(
                  color: AppColors.deepGreen,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.lightMint.withValues(alpha: 0.5),
                  ),
                ),
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('rooms')
                      .orderBy('createdAt', descending: true)
                      .limit(5)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No rooms found',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      );
                    }

                    final rooms = snapshot.data!.docs;

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: rooms.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1, indent: 24, endIndent: 24),
                      itemBuilder: (context, index) {
                        final roomData =
                            rooms[index].data() as Map<String, dynamic>;
                        final roomName =
                            roomData['title'] as String? ?? 'Untitled';
                        final members = roomData['members'] as List? ?? [];
                        final participantCount = members.length.toString();
                        final engagement = ((members.length * 10) % 100)
                            .toString();

                        return Padding(
                          padding: const EdgeInsets.all(24),
                          child: Row(
                            children: [
                              Text(
                                '${index + 1}',
                                style: AppTypography.titleLarge.copyWith(
                                  color: AppColors.deepGreen,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      roomName,
                                      style: AppTypography.bodyMedium.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$participantCount participants',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  '$engagement%',
                                  style: AppTypography.labelLarge.copyWith(
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<Map<String, dynamic>> _fetchMetrics() async {
    try {
      final db = FirebaseFirestore.instance;

      final usersSnapshot = await db.collection('userCredentials').get();
      final userCount = usersSnapshot.docs.length;

      final roomsSnapshot = await db.collection('rooms').get();
      final roomCount = roomsSnapshot.docs.length;

      int activeRooms = 0;
      for (var doc in roomsSnapshot.docs) {
        try {
          final membersSnapshot = await db
              .collection('rooms')
              .doc(doc.id)
              .collection('members')
              .get();
          if (membersSnapshot.docs.isNotEmpty) {
            activeRooms++;
          }
        } catch (_) {
          // Skip rooms with query errors
        }
      }

      final filesSnapshot = await db.collection('files').get();
      final fileCount = filesSnapshot.docs.length;

      final activitiesSnapshot = await db.collection('activity_logs').get();
      final activityCount = activitiesSnapshot.docs.length;

      return {
        'userCount': userCount,
        'roomCount': roomCount,
        'activeRooms': activeRooms,
        'fileCount': fileCount,
        'activityCount': activityCount,
      };
    } catch (e) {
      debugPrint('Error fetching metrics: $e');
      return {};
    }
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String change,
    required bool isPositive,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPositive
                      ? AppColors.success.withValues(alpha: 0.1)
                      : AppColors.danger.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  change,
                  style: AppTypography.labelSmall.copyWith(
                    color: isPositive ? AppColors.success : AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: AppTypography.displaySmall.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartBar(String label, double percent, double availableHeight) {
    final pct = (percent.clamp(0.0, 100.0)) / 100.0;
    const barWidth = 44.0;
    const labelHeight = 18.0;
    const labelSpacing = 8.0;

    // Compute the maximum bar height available after reserving label space.
    final maxBarHeight = (availableHeight - labelHeight - labelSpacing).clamp(
      0.0,
      double.infinity,
    );
    final barHeight = (maxBarHeight * pct).clamp(0.0, maxBarHeight);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: SizedBox(
        width: barWidth,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: maxBarHeight,
                minHeight: 0,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: barWidth,
                height: barHeight,
                decoration: BoxDecoration(
                  color: AppColors.deepGreen,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(6),
                    topRight: Radius.circular(6),
                  ),
                ),
              ),
            ),
            const SizedBox(height: labelSpacing),
            SizedBox(
              height: labelHeight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
