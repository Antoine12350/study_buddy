import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import 'admin_overview_page.dart';
import 'admin_users_page.dart';
import 'admin_study_rooms_page.dart';
import 'admin_analytics_page.dart';

class AdminDashboardShell extends StatefulWidget {
  const AdminDashboardShell({super.key, required this.userEmail});

  final String userEmail;

  @override
  State<AdminDashboardShell> createState() => _AdminDashboardShellState();
}

class _AdminDashboardShellState extends State<AdminDashboardShell> {
  int _selectedIndex = 0;

  late final List<_AdminNavItem> _navItems = [
    _AdminNavItem(
      icon: Icons.dashboard_outlined,
      label: 'Overview',
      page: AdminOverviewPage(userEmail: widget.userEmail),
    ),
    _AdminNavItem(
      icon: Icons.people_outline,
      label: 'Users',
      page: AdminUsersPage(userEmail: widget.userEmail),
    ),
    _AdminNavItem(
      icon: Icons.meeting_room_outlined,
      label: 'Study Rooms',
      page: AdminStudyRoomsPage(userEmail: widget.userEmail),
    ),
    _AdminNavItem(
      icon: Icons.analytics_outlined,
      label: 'Analytics',
      page: AdminAnalyticsPage(userEmail: widget.userEmail),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;

    return Scaffold(
      backgroundColor: AppColors.parchment,
      body: SafeArea(
        child: Row(
          children: [
            // Sidebar
            if (!isMobile)
              Container(
                width: 240,
                color: AppColors.white,
                child: _buildSidebar(),
              ),
            // Main content
            Expanded(
              child: Column(
                children: [
                  // Top bar
                  Container(
                    height: 70,
                    color: AppColors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (isMobile)
                          IconButton(
                            icon: const Icon(Icons.menu),
                            onPressed: () => _showMobileSidebar(),
                          )
                        else
                          Text(
                            _navItems[_selectedIndex].label,
                            style: AppTypography.headlineMedium.copyWith(
                              color: AppColors.deepGreen,
                            ),
                          ),
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppColors.softMint,
                              child: const Icon(
                                Icons.admin_panel_settings,
                                color: AppColors.deepGreen,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              'Admin',
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _handleLogout,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Text(
                                    'logout',
                                    style: AppTypography.labelLarge.copyWith(
                                      color: AppColors.deepGreen,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  // Page content
                  Expanded(child: _navItems[_selectedIndex].page),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.softMint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.school,
                  color: AppColors.deepGreen,
                  size: 20,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'StudyBuddy',
                style: AppTypography.titleLarge.copyWith(
                  color: AppColors.deepGreen,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: _navItems.length,
            itemBuilder: (context, index) {
              final item = _navItems[index];
              final isSelected = _selectedIndex == index;

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.softMint : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _selectedIndex = index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            item.icon,
                            color: isSelected
                                ? AppColors.deepGreen
                                : AppColors.textSecondary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.label,
                              style: AppTypography.bodyMedium.copyWith(
                                color: isSelected
                                    ? AppColors.deepGreen
                                    : AppColors.textSecondary,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showMobileSidebar() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        color: AppColors.white,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Navigation',
                style: AppTypography.titleLarge.copyWith(
                  color: AppColors.deepGreen,
                ),
              ),
            ),
            const Divider(height: 1),
            ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _navItems.length,
              itemBuilder: (context, index) {
                final item = _navItems[index];
                return ListTile(
                  leading: Icon(item.icon, color: AppColors.deepGreen),
                  title: Text(item.label),
                  onTap: () {
                    setState(() => _selectedIndex = index);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await AppAuthService.instance.signOut();
      if (mounted) {
        context.go('/');
      }
    }
  }
}

class _AdminNavItem {
  final IconData icon;
  final String label;
  final Widget page;

  _AdminNavItem({required this.icon, required this.label, required this.page});
}
