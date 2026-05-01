import 'package:flutter/material.dart';

import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import '../services/room_service.dart';
import '../services/video_call_service.dart';
import 'platform_video_call_page.dart';

class RoomVideoCallPage extends StatefulWidget {
  const RoomVideoCallPage({
    super.key,
    required this.roomId,
    required this.roomTitle,
  });

  final String roomId;
  final String roomTitle;

  @override
  State<RoomVideoCallPage> createState() => _RoomVideoCallPageState();
}

class _RoomVideoCallPageState extends State<RoomVideoCallPage> {
  bool _isLoading = false;

  Future<void> _joinCall() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      if (!mounted) return;

      // Get current user email to check if they're room owner
      final currentUserEmail = AppAuthService.instance.currentUserEmail;

      // Get room creator email to check if user is owner
      final roomCreatorEmail = RoomService.instance.getRoomCreatorEmail(
        widget.roomId,
      );
      final isRoomOwner = roomCreatorEmail == currentUserEmail;

      // Log activity
      await VideoCallService.instance.joinCall(
        roomId: widget.roomId,
        roomTitle: widget.roomTitle,
      );

      if (mounted) {
        // Navigate to platform-aware video call page (web or mobile)
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PlatformVideoCallPage(
              roomId: widget.roomId,
              roomTitle: widget.roomTitle,
              isRoomOwner: isRoomOwner,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog(
          'Error',
          'An unexpected error occurred: ${e.toString()}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _startCall() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      await RoomService.instance.setCallActive(
        roomId: widget.roomId,
        roomTitle: widget.roomTitle,
        active: true,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Video call started! Members can now join.'),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 3),
        ),
      );

      // Log activity
      await VideoCallService.instance.joinCall(
        roomId: widget.roomId,
        roomTitle: widget.roomTitle,
      );

      if (mounted) {
        // Navigate to platform-aware video call page (web or mobile)
        // The person starting the call is the moderator/host
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PlatformVideoCallPage(
              roomId: widget.roomId,
              roomTitle: widget.roomTitle,
              isRoomOwner: true, // Person starting call is the host
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog(
          'Error Starting Call',
          'Failed to start the call: ${e.toString()}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _endCall() async {
    if (_isLoading) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Call'),
        content: const Text(
          'Are you sure you want to end the video call for all members?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End Call', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);

    try {
      await RoomService.instance.setCallActive(
        roomId: widget.roomId,
        roomTitle: widget.roomTitle,
        active: false,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Call ended for this room'),
          backgroundColor: AppColors.textSecondary,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (mounted) {
        _showErrorDialog('Error', 'Failed to end the call: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _copyInviteLink() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final success = await VideoCallService.instance.copyInviteLink(
        widget.roomId,
      );

      if (!mounted) {
        setState(() => _isLoading = false);
        return;
      }

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Invite link copied to clipboard! 🎉'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        _showErrorDialog(
          'Copy Failed',
          'Could not copy the invite link. Please try again.',
        );
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog(
          'Error',
          'An unexpected error occurred: ${e.toString()}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = AppAuthService.instance.currentUserEmail;
    final inviteLink = VideoCallService.instance.getInviteLink(widget.roomId);
    final isCreator =
        email != null &&
        RoomService.instance.isRoomCreator(widget.roomId, email);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Video Call - ${widget.roomTitle}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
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
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: email == null
          ? const Center(
              child: Text('Please sign in again to use video calls.'),
            )
          : _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF06D6A0)),
              ),
            )
          : AnimatedBuilder(
              animation: RoomService.instance,
              builder: (context, _) {
                final members = RoomService.instance.getMembers(widget.roomId);
                final onlineMembers = members.where((m) => m.online).toList();
                final callActive = RoomService.instance.isCallActive(
                  widget.roomId,
                );

                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // Main Call Control Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Video Conference',
                            style: AppTypography.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Live study session with ${members.length} member${members.length != 1 ? 's' : ''}',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: callActive
                                  ? AppColors.success.withValues(alpha: 0.1)
                                  : Colors.amber.shade100,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: callActive
                                    ? AppColors.success
                                    : Colors.amber.shade300,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  callActive
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_off,
                                  size: 16,
                                  color: callActive
                                      ? AppColors.success
                                      : Colors.amber.shade700,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  callActive
                                      ? 'Call Active - Ready to join'
                                      : 'Call Inactive - Host will start soon',
                                  style: AppTypography.labelLarge.copyWith(
                                    color: callActive
                                        ? AppColors.success
                                        : Colors.amber.shade700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF06D6A0,
                              ).withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(
                                  0xFF06D6A0,
                                ).withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.link,
                                      size: 18,
                                      color: AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Invite Link',
                                      style: AppTypography.labelLarge.copyWith(
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                SelectableText(
                                  inviteLink,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: const Color(0xFF0D4A5C),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _isLoading
                                      ? null
                                      : (isCreator
                                            ? _startCall
                                            : (callActive ? _joinCall : null)),
                                  icon: Icon(
                                    isCreator
                                        ? Icons.play_arrow
                                        : Icons.videocam,
                                  ),
                                  label: Text(
                                    isCreator
                                        ? (callActive
                                              ? 'Open Call'
                                              : 'Start Call')
                                        : (callActive
                                              ? 'Join Call'
                                              : 'Waiting...'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              if (isCreator)
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _isLoading || !callActive
                                        ? null
                                        : _endCall,
                                    icon: const Icon(Icons.call_end),
                                    label: const Text('End Call'),
                                  ),
                                )
                              else
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _isLoading
                                        ? null
                                        : _copyInviteLink,
                                    icon: const Icon(Icons.copy),
                                    label: const Text('Copy Link'),
                                  ),
                                ),
                            ],
                          ),
                          if (!isCreator && !callActive) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info,
                                    size: 18,
                                    color: Colors.blue.shade700,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'The room host will start the call soon. Stand by!',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: Colors.blue.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Members Section
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 12,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Room Members',
                                style: AppTypography.titleLarge,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF06D6A0,
                                  ).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${onlineMembers.length}/${members.length}',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: const Color(0xFF0D4A5C),
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${onlineMembers.length} online of ${members.length} total',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (members.isEmpty)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 24,
                                ),
                                child: Text(
                                  'No members have joined yet',
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            )
                          else
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: members.map((member) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: member.online
                                        ? const Color(
                                            0xFF06D6A0,
                                          ).withValues(alpha: 0.1)
                                        : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: member.online
                                          ? const Color(0xFF06D6A0)
                                          : Colors.grey.shade300,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 12,
                                        backgroundColor: member.online
                                            ? const Color(0xFF06D6A0)
                                            : Colors.grey.shade400,
                                        child: Text(
                                          member.name.isNotEmpty
                                              ? member.name[0].toUpperCase()
                                              : '?',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            member.name,
                                            style: AppTypography.labelLarge
                                                .copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          Text(
                                            member.online
                                                ? 'Online'
                                                : 'Offline',
                                            style: AppTypography.labelSmall
                                                .copyWith(
                                                  color: member.online
                                                      ? const Color(0xFF06D6A0)
                                                      : Colors.grey.shade600,
                                                  fontSize: 10,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
