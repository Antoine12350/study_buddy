import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../app/theme/app_theme.dart';

class AdminOverviewPage extends StatefulWidget {
  const AdminOverviewPage({super.key, required this.userEmail});

  final String userEmail;

  @override
  State<AdminOverviewPage> createState() => _AdminOverviewPageState();
}

class _AdminOverviewPageState extends State<AdminOverviewPage> {
  late Future<Map<String, dynamic>> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = _loadStats();
  }

  Future<Map<String, dynamic>> _loadStats() async {
    try {
      final db = FirebaseFirestore.instance;

      // Fetch user count
      final usersSnapshot = await db.collection('userCredentials').get();
      final userCount = usersSnapshot.docs.length;

      // Fetch rooms count
      final roomsSnapshot = await db.collection('rooms').get();
      final roomCount = roomsSnapshot.docs.length;

      // Count active rooms (rooms with members in subcollection)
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

      // Fetch total files
      final filesSnapshot = await db.collection('files').get();
      final fileCount = filesSnapshot.docs.length;

      // Fetch activity count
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
      debugPrint('Error loading stats: $e');
      return {
        'userCount': 0,
        'roomCount': 0,
        'activeRooms': 0,
        'fileCount': 0,
        'activityCount': 0,
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dashboard Overview',
            style: AppTypography.displayMedium.copyWith(
              color: AppColors.deepGreen,
            ),
          ),
          const SizedBox(height: 32),
          // Stats Grid
          FutureBuilder<Map<String, dynamic>>(
            future: _statsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final stats = snapshot.data ?? {};

              return GridView.count(
                crossAxisCount: MediaQuery.of(context).size.width > 1200
                    ? 4
                    : 2,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStatCard(
                    title: 'Total Users',
                    value: '${stats['userCount'] ?? 0}',
                    icon: Icons.people,
                    color: AppColors.deepGreen,
                  ),
                  _buildStatCard(
                    title: 'Active Rooms',
                    value: '${stats['activeRooms'] ?? 0}',
                    icon: Icons.meeting_room,
                    color: AppColors.teal,
                  ),
                  _buildStatCard(
                    title: 'Study Rooms',
                    value: '${stats['roomCount'] ?? 0}',
                    icon: Icons.home_work,
                    color: const Color(0xFF2E7D32),
                  ),
                  _buildStatCard(
                    title: 'Total Files',
                    value: '${stats['fileCount'] ?? 0}',
                    icon: Icons.trending_up,
                    color: const Color(0xFF5E35B1),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 40),
          // Recent Activity
          Text(
            'Recent System Activity',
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
            child: FutureBuilder<QuerySnapshot>(
              future: FirebaseFirestore.instance
                  .collection('activity_logs')
                  .orderBy('timestamp', descending: true)
                  .limit(5)
                  .get(),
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
                      'No activities yet',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                }

                final docs = snapshot.data!.docs;

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: docs.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1, indent: 24, endIndent: 24),
                  itemBuilder: (context, index) {
                    final activity = docs[index].data() as Map<String, dynamic>;
                    final timestamp = activity['timestamp'] as Timestamp?;
                    final type = activity['type'] ?? 'Unknown';
                    final userEmail = activity['userEmail'] ?? 'Unknown';

                    final timeAgo = timestamp != null
                        ? _getTimeAgo(timestamp.toDate())
                        : 'Unknown time';

                    return Padding(
                      padding: const EdgeInsets.all(24),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.softMint,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              _getActivityIcon(type),
                              color: AppColors.deepGreen,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _formatActivityType(type),
                                  style: AppTypography.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  userEmail,
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            timeAgo,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textTertiary,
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
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return dateTime.toString().split('.')[0];
    }
  }

  String _formatActivityType(String type) {
    return type
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word[0].toUpperCase() + word.substring(1).toLowerCase())
        .join(' ');
  }

  IconData _getActivityIcon(String type) {
    if (type.contains('login')) return Icons.login;
    if (type.contains('file')) return Icons.file_present;
    if (type.contains('room')) return Icons.meeting_room;
    if (type.contains('user')) return Icons.person;
    return Icons.event_note;
  }

  Widget _buildStatCard({
    required String title,
    required String value,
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
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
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
}
