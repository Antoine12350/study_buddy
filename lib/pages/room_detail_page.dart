import 'package:flutter/material.dart';

import '../app/theme/app_theme.dart';
import 'joined_students_page.dart';
import 'room_video_call_page.dart';
import '../services/app_auth_service.dart';
import '../services/room_service.dart';

class RoomDetailPage extends StatelessWidget {
  const RoomDetailPage({
    super.key,
    required this.roomId,
    required this.title,
    required this.subtitle,
  });

  final String roomId;

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Room details'),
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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 640;

          return SingleChildScrollView(
            padding: EdgeInsets.all(isCompact ? 16 : 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: <Color>[AppColors.deepGreen, AppColors.teal],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: AppColors.deepGreen.withValues(alpha: 0.18),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'ROOM OVERVIEW',
                            style: TextStyle(
                              color: AppColors.mint,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            title,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isCompact ? 30 : 38,
                              height: 1.08,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            subtitle,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: isCompact ? 14 : 15,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'What you can do here',
                            style: AppTypography.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Join the room to see the current participants or open a video call when you are ready to meet live.',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          LayoutBuilder(
                            builder: (context, actionConstraints) {
                              final actionsStacked =
                                  actionConstraints.maxWidth < 520;

                              final joinButton = SizedBox(
                                width: actionsStacked ? double.infinity : null,
                                child: FilledButton(
                                  onPressed: () async {
                                    final email = AppAuthService
                                        .instance
                                        .currentUserEmail;
                                    final displayName =
                                        email?.split('@').first ?? 'Student';

                                    if (email != null) {
                                      await RoomService.instance.joinRoom(
                                        roomId: roomId,
                                        roomTitle: title,
                                        userEmail: email,
                                        userDisplayName: displayName,
                                      );
                                    }

                                    if (!context.mounted) {
                                      return;
                                    }

                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => JoinedStudentsPage(
                                          roomId: roomId,
                                          roomTitle: title,
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Join room'),
                                ),
                              );

                              final videoButton = SizedBox(
                                width: actionsStacked ? double.infinity : null,
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => RoomVideoCallPage(
                                          roomId: roomId,
                                          roomTitle: title,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.videocam_outlined),
                                  label: const Text('Video call'),
                                ),
                              );

                              if (actionsStacked) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    joinButton,
                                    const SizedBox(height: 12),
                                    videoButton,
                                  ],
                                );
                              }

                              return Row(
                                children: <Widget>[
                                  Expanded(child: joinButton),
                                  const SizedBox(width: 12),
                                  Expanded(child: videoButton),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
