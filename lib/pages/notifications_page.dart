import 'package:flutter/material.dart';

import '../app/theme/app_theme.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: AppTypography.headlineMedium),
        backgroundColor: const Color(0xFF0D4A5C),
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0D4A5C), Color(0xFF1B6B82)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          _ActionCard(
            title: 'Advanced Calculus Thesis',
            subtitle:
                'Final submission due in 4 hours. Ensure all citations are formatted.',
            tag: 'Deadline looming',
            primaryLabel: 'Submit now',
            secondaryLabel: 'Dismiss',
          ),
          const SizedBox(height: AppSpacing.md),
          _ActionCard(
            title: 'Organic Chemistry Room',
            subtitle: 'Invited by Julian V.',
            tag: 'Room invite',
            primaryLabel: 'Accept',
            secondaryLabel: 'Decline',
          ),
          const SizedBox(height: AppSpacing.xl),
          const Text('Earlier This Week', style: AppTypography.displayMedium),
          const SizedBox(height: AppSpacing.md),
          const _InfoTile(
            title: 'New resource added to Renaissance Art History',
            subtitle: 'Professor Sterling uploaded "The Medici Influence.pdf"',
            age: '2d ago',
          ),
          const _InfoTile(
            title: 'Deep Work Session Milestone',
            subtitle: 'You reached 25 focused study hours this month.',
            age: '3d ago',
          ),
          const _InfoTile(
            title: '3 new messages in Physics Study Group',
            subtitle: 'Open rooms to read and respond.',
            age: '4d ago',
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.parchment,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: <Widget>[
                Icon(Icons.check_circle, color: AppColors.mint, size: 38),
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'You are all caught up',
                  style: AppTypography.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Take this quiet moment to start a new focus session or organize your notes.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.primaryLabel,
    required this.secondaryLabel,
  });

  final String title;
  final String subtitle;
  final String tag;
  final String primaryLabel;
  final String secondaryLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            tag.toUpperCase(),
            style: AppTypography.labelSmall.copyWith(
              letterSpacing: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: AppTypography.displaySmall.copyWith(height: 1.05)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            subtitle,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.35,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              FilledButton(onPressed: () {}, child: Text(primaryLabel)),
              const SizedBox(width: AppSpacing.sm),
              OutlinedButton(onPressed: () {}, child: Text(secondaryLabel)),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.title,
    required this.subtitle,
    required this.age,
  });

  final String title;
  final String subtitle;
  final String age;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            backgroundColor: AppColors.mint,
            child: const Icon(
              Icons.notifications_outlined,
              color: AppColors.deepGreen,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: AppTypography.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            age,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
