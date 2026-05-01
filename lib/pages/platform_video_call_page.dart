import 'package:flutter/material.dart';

import 'mobile_webview_video_call_page.dart'
    if (dart.library.html) 'web_video_call_page.dart'
    as video_call_impl;

/// Platform-aware video call page
/// - Web: HTML iframe embedded Jitsi
/// - Mobile: WebView embedded Jitsi
class PlatformVideoCallPage extends StatelessWidget {
  const PlatformVideoCallPage({
    super.key,
    required this.roomId,
    required this.roomTitle,
    required this.isRoomOwner,
  });

  final String roomId;
  final String roomTitle;
  final bool isRoomOwner;

  @override
  Widget build(BuildContext context) {
    return video_call_impl.createVideoCallPage(
      roomId: roomId,
      roomTitle: roomTitle,
      isRoomOwner: isRoomOwner,
    );
  }
}
