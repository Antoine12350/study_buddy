import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'activity_logger_service.dart';
import 'app_auth_service.dart';
import 'user_profile_service.dart';

/// Professional video calling service using Jitsi Meet
/// Provides secure, open-source video conferencing
class VideoCallService {
  VideoCallService._();

  static final VideoCallService instance = VideoCallService._();

  /// Generate a normalized conference room ID for Jitsi Meet
  String getConferenceRoomId(String roomId) {
    final normalizedRoomId = roomId.trim().toLowerCase();
    return 'studybuddy-$normalizedRoomId';
  }

  /// Build the complete Jitsi Meet URI with professional conference configuration
  /// Optimized for embedded WebView with full moderator/member support
  Uri getInviteUri(String roomId) {
    final conferenceRoomId = getConferenceRoomId(roomId);
    final baseUrl =
        'https://meet.jit.si/${Uri.encodeComponent(conferenceRoomId)}';

    // Get user information for configuration
    final email = AppAuthService.instance.currentUserEmail;
    final profile = email != null
        ? UserProfileService.instance.getProfile(email)
        : null;
    final displayName = _getDisplayName(profile, email);

    // Professional Jitsi configuration with WebView optimization
    final config = <String, String>{
      // ============ CRITICAL: USER IDENTIFICATION FOR MODERATOR SUPPORT ============
      'userInfo.displayName': displayName,
      // ignore: use_null_aware_elements
      if (email != null) 'userInfo.email': email,

      // ============ CONFERENCE ROOM SETUP ============
      'config.subject': 'Study Buddy Video Conference',
      'config.doNotStoreRoom': 'false', // Allows conference persistence
      // ============ AUTO-JOIN & QUICK START ============
      'config.prejoinPageEnabled':
          'false', // Skip prejoin - go straight to conference
      'config.autoEnableVideoOnStart': 'true',
      'config.autoEnableAudioOnStart': 'true',
      'config.startWithVideoMuted': 'false',
      'config.startWithAudioMuted': 'false',

      // ============ AUDIO PROFESSIONAL SETTINGS ============
      'config.disableAudioLevels': 'false', // Show audio levels
      'config.enableNoisyMicDetection': 'true', // Detect and warn about noise
      'config.audioProcessing': 'true', // Enable audio processing
      'config.echoCancellation': 'true', // Echo cancellation
      'config.noiseSuppression': 'true', // Noise suppression
      'config.stereo': 'false',

      // ============ VIDEO QUALITY & PERFORMANCE ============
      'config.resolution': '480',
      'config.constraints.video.height.ideal': '480',
      'config.constraints.video.height.max': '720',
      'config.simulcast': 'true', // Adaptive bitrate
      'config.enableLayerSuspension': 'true', // Better bandwidth management
      // ============ NETWORK & CONNECTIVITY (CRITICAL FOR WEBVIEW) ============
      'config.p2p.enabled': 'true', // Enable peer-to-peer for lower latency
      'config.p2p.useStunTurn': 'true', // Use STUN/TURN for NAT traversal
      'config.openBridgeChannel': 'true', // Better connectivity
      'config.enableIceRestart': 'true', // Auto-recovery from connection issues
      // ============ LAYOUT & UI CUSTOMIZATION ============
      'config.toolbarButtons':
          'camera,microphone,profile,chat,settings,hangup,info',
      'config.enableWelcomePage': 'false',
      'config.desktopSharingSources': 'screen',

      // ============ MODERATOR & CONFERENCE SETTINGS ============
      'config.localRecording': 'true', // Allow local recording
      'config.transcription': 'true', // Enable transcription if available
      'config.requireDisplayName': 'true', // Require display name (already set)
      // ============ WEBVIEW OPTIMIZATION ============
      'config.disableInviteFunctions': 'false', // Allow invites
      'config.useNullCodec': 'false',
    };

    // Build hash string
    final hashParams = config.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');

    return Uri.parse('$baseUrl#$hashParams');
  }

  /// Get the invite link as a string
  String getInviteLink(String roomId) => getInviteUri(roomId).toString();

  /// Join a video call with comprehensive error handling and logging
  Future<bool> joinCall({
    required String roomId,
    required String roomTitle,
  }) async {
    try {
      final inviteUri = getInviteUri(roomId);
      final email = AppAuthService.instance.currentUserEmail;
      final profile = email != null
          ? UserProfileService.instance.getProfile(email)
          : null;

      final displayName = _getDisplayName(profile, email);

      if (kDebugMode) {
        debugPrint('═' * 60);
        debugPrint('[VideoCallService] 🎥 VIDEO CALL DEBUG INFO');
        debugPrint('═' * 60);
        debugPrint('[VideoCallService] Room Title: "$roomTitle"');
        debugPrint('[VideoCallService] Room ID: "$roomId"');
        debugPrint(
          '[VideoCallService] Conference ID: "${getConferenceRoomId(roomId)}"',
        );
        debugPrint('[VideoCallService] Display Name: "$displayName"');
        debugPrint(
          '[VideoCallService] User Email: "${email ?? "Not logged in"}"',
        );
        debugPrint('[VideoCallService] Full URL: ${inviteUri.toString()}');
        debugPrint('═' * 60);
      }

      // Check if URL can be launched
      if (!await canLaunchUrl(inviteUri)) {
        if (kDebugMode) {
          debugPrint('[VideoCallService] ❌ ERROR: Cannot launch URL');
          debugPrint('[VideoCallService] URL: $inviteUri');
        }
        return false;
      }

      // Launch the video call in-app webview
      final launched = await launchUrl(
        inviteUri,
        mode: LaunchMode.inAppWebView,
        webOnlyWindowName: roomTitle,
      );

      if (!launched) {
        if (kDebugMode) {
          debugPrint('[VideoCallService] ❌ ERROR: Failed to launch video call');
        }
        return false;
      }

      // Log the activity
      if (email != null) {
        try {
          await ActivityLoggerService.instance.logActivity(
            type: ActivityType.videoCallStarted,
            description: 'Joined video call: $roomTitle',
            metadata: <String, dynamic>{
              'roomId': roomId,
              'roomTitle': roomTitle,
              'conferenceRoomId': getConferenceRoomId(roomId),
              'displayName': displayName,
              'timestamp': DateTime.now().toIso8601String(),
            },
          );
        } catch (e) {
          if (kDebugMode) {
            debugPrint(
              '[VideoCallService] ⚠️ Warning: Failed to log activity: $e',
            );
          }
        }
      }

      if (kDebugMode) {
        debugPrint('[VideoCallService] ✅ Successfully launched video call');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[VideoCallService] ❌ ERROR: Unexpected error joining call: $e',
        );
      }
      return false;
    }
  }

  /// Copy invite link to clipboard with feedback
  Future<bool> copyInviteLink(String roomId) async {
    try {
      final inviteLink = getInviteLink(roomId);
      await Clipboard.setData(ClipboardData(text: inviteLink));

      if (kDebugMode) {
        debugPrint('[VideoCallService] Invite link copied to clipboard');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[VideoCallService] ERROR: Failed to copy invite link: $e');
      }
      return false;
    }
  }

  /// Extract display name from profile or email
  String _getDisplayName(UserProfile? profile, String? email) {
    if (profile != null && profile.name.isNotEmpty) {
      return profile.name;
    }

    if (email != null && email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'Study Buddy Member';
  }
}
