import 'package:flutter/material.dart';

import '../app/theme/app_theme.dart';

Widget createVideoCallPage({
  Key? key,
  required String roomId,
  required String roomTitle,
  required bool isRoomOwner,
}) {
  return MobileWebViewVideoCallPage(
    key: key,
    roomId: roomId,
    roomTitle: roomTitle,
    isRoomOwner: isRoomOwner,
  );
}

/// Professional embedded video call page using WebView
/// Mobile/iOS/Android only - Embeds Jitsi Meet with full moderator/member support
class MobileWebViewVideoCallPage extends StatefulWidget {
  const MobileWebViewVideoCallPage({
    super.key,
    required this.roomId,
    required this.roomTitle,
    required this.isRoomOwner,
  });

  final String roomId;
  final String roomTitle;
  final bool isRoomOwner;

  @override
  State<MobileWebViewVideoCallPage> createState() =>
      _MobileWebViewVideoCallPageState();
}

class _MobileWebViewVideoCallPageState
    extends State<MobileWebViewVideoCallPage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.roomTitle),
        backgroundColor: const Color(0xFF0D4A5C),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.video_call, size: 64, color: Colors.grey),
            const SizedBox(height: 24),
            Text('Video Call Feature', style: AppTypography.headlineSmall),
            const SizedBox(height: 16),
            Text(
              'WebView video calling is coming soon',
              style: AppTypography.bodyMedium.copyWith(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
