// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../app/theme/app_theme.dart';
import '../services/video_call_service.dart';

Widget createVideoCallPage({
  Key? key,
  required String roomId,
  required String roomTitle,
  required bool isRoomOwner,
}) {
  return WebVideoCallPage(
    key: key,
    roomId: roomId,
    roomTitle: roomTitle,
    isRoomOwner: isRoomOwner,
  );
}

/// Web-optimized embedded video call page using HTML iframe
/// Works seamlessly on Flutter web (Chrome, Firefox, etc)
class WebVideoCallPage extends StatefulWidget {
  const WebVideoCallPage({
    super.key,
    required this.roomId,
    required this.roomTitle,
    required this.isRoomOwner,
  });

  final String roomId;
  final String roomTitle;
  final bool isRoomOwner;

  @override
  State<WebVideoCallPage> createState() => _WebVideoCallPageState();
}

class _WebVideoCallPageState extends State<WebVideoCallPage> {
  bool _isLoading = true;
  String _loadingMessage = 'Initializing video conference...';
  bool _hasError = false;
  String _errorMessage = '';
  String? _iframeUrl;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
  }

  void _initializeWebView() {
    try {
      final jitsiUrl = VideoCallService.instance.getInviteUri(widget.roomId);

      if (mounted) {
        setState(() {
          _isLoading = true;
          _loadingMessage = 'Connecting to conference...';
          _hasError = false;
          _iframeUrl = jitsiUrl.toString();
        });
      }

      // Simulate load completion
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && _hasError == false) {
          setState(() => _isLoading = false);
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = 'Error initializing conference: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _leaveCall() async {
    try {
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error leaving call: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Leave Video Call?'),
            content: const Text(
              'Are you sure you want to leave the conference?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Leave', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        );
        if (confirm ?? false) {
          await _leaveCall();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.roomTitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      widget.isRoomOwner ? 'Host' : 'Participant',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Tooltip(
                  message: 'Call is active',
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: const Color(0xFF06D6A0),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF06D6A0,
                              ).withValues(alpha: 0.5),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Live',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Stack(
          children: [
            // Embed Jitsi iframe directly (Web platform)
            if (!_hasError && !_isLoading && _iframeUrl != null)
              _WebIFrameContainer(url: _iframeUrl!, roomId: widget.roomId),

            // Loading overlay
            if (_isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.7),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color(0xFF06D6A0),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _loadingMessage,
                        style: AppTypography.bodyMedium.copyWith(
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${widget.roomTitle} • ${widget.isRoomOwner ? 'Host' : 'Participant'}',
                        style: AppTypography.bodySmall.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Error overlay
            if (_hasError)
              Container(
                color: Colors.black.withValues(alpha: 0.7),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage,
                        style: AppTypography.bodyMedium.copyWith(
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _hasError = false;
                            _isLoading = true;
                          });
                          _initializeWebView();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF06D6A0),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 12,
                          ),
                        ),
                        child: const Text(
                          'Retry',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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

/// Web-specific widget to embed Jitsi iframe
class _WebIFrameContainer extends StatefulWidget {
  const _WebIFrameContainer({required this.url, required this.roomId});

  final String url;
  final String roomId;

  @override
  State<_WebIFrameContainer> createState() => _WebIFrameContainerState();
}

class _WebIFrameContainerState extends State<_WebIFrameContainer> {
  late String _containerId;

  @override
  void initState() {
    super.initState();
    _containerId = 'jitsi-container-${widget.roomId}';

    // Create and inject iframe into DOM after frame is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _injectIframe();
    });
  }

  void _injectIframe() {
    try {
      // Create new iframe
      final iframe = web.HTMLIFrameElement()
        ..src = widget.url
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.borderRadius = '0px'
        ..setAttribute(
          'allow',
          'camera; microphone; display-capture; clipboard-write; clipboard-read; fullscreen',
        )
        ..setAttribute('id', 'jitsi-iframe-${widget.roomId}');

      // Find the container and inject the iframe
      final container = web.document.getElementById(_containerId);
      if (container != null) {
        // Clear existing children
        while (container.firstChild != null) {
          container.removeChild(container.firstChild!);
        }
        container.appendChild(iframe);
      }
    } catch (e) {
      debugPrint('Error injecting iframe: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Create a container div that will hold the iframe
    return SizedBox.expand(
      child: HtmlElementView(
        viewType: _containerId,
        onPlatformViewCreated: (_) {
          _injectIframe();
        },
      ),
    );
  }

  @override
  void dispose() {
    try {
      final container = web.document.getElementById(_containerId);
      container?.remove();
    } catch (e) {
      debugPrint('Error cleaning up iframe: $e');
    }
    super.dispose();
  }
}
