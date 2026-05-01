import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:convert';

import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import '../services/room_service.dart';
import '../services/video_call_service.dart';
import '../utils/animations.dart';
import 'room_video_call_page.dart';

class JoinedStudentsPage extends StatefulWidget {
  const JoinedStudentsPage({
    super.key,
    required this.roomId,
    required this.roomTitle,
  });

  final String roomId;
  final String roomTitle;

  @override
  State<JoinedStudentsPage> createState() => _JoinedStudentsPageState();
}

class _JoinedStudentsPageState extends State<JoinedStudentsPage> {
  final _messageController = TextEditingController();
  final _messagesScrollController = ScrollController();
  bool _isTyping = false;
  final ImagePicker _imagePicker = ImagePicker();

  String _formatTime(DateTime dateTime) {
    final hour24 = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$hour12:$minute $period';
  }

  /// Pick image from camera or gallery
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(source: source);
      if (pickedFile != null) {
        // For now, we'll just add the image path to the message
        // In a production app, you'd upload to Firebase Storage and embed the URL
        final imageBytes = await pickedFile.readAsBytes();
        final base64Image = base64Encode(imageBytes);
        final email = AppAuthService.instance.currentUserEmail;
        if (email == null) return;

        // Send message with image attachment
        await RoomService.instance.sendMessage(
          roomId: widget.roomId,
          text: '[Shared an image: ${pickedFile.name}]',
          senderEmail: email,
          senderName: email.split('@').first,
          imageBase64: base64Image,
        );

        setState(() => _isTyping = false);
        _scrollToBottom();

        if (!context.mounted) return;
        // ignore: use_build_context_synchronously
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image shared! 📸'),
            backgroundColor: Color(0xFF06D6A0),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking image: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Pick file from device
  Future<void> _pickFile() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final fileBytes = await result.files.first.xFile.readAsBytes();
        final base64File = base64Encode(fileBytes);
        final email = AppAuthService.instance.currentUserEmail;
        if (email == null) return;

        // Send message with file attachment
        await RoomService.instance.sendMessage(
          roomId: widget.roomId,
          text: '[Shared a file: ${file.name}]',
          senderEmail: email,
          senderName: email.split('@').first,
          fileBase64: base64File,
          fileName: file.name,
        );

        setState(() => _isTyping = false);
        _scrollToBottom();

        if (!context.mounted) return;
        // ignore: use_build_context_synchronously
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('File "${file.name}" shared! 📎'),
            backgroundColor: const Color(0xFF06D6A0),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking file: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Show image/file picker options
  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_outlined,
                  color: Color(0xFF0D4A5C),
                ),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.image_outlined,
                  color: Color(0xFF0D4A5C),
                ),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.attach_file_outlined,
                  color: Color(0xFF0D4A5C),
                ),
                title: const Text('Share a File'),
                onTap: () {
                  Navigator.pop(context);
                  _pickFile();
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  /// Scroll to bottom of messages
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_messagesScrollController.hasClients) return;
      _messagesScrollController.animateTo(
        _messagesScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _setCurrentUserPresence(bool online) async {
    final email = AppAuthService.instance.currentUserEmail;
    if (email == null) {
      return;
    }

    await RoomService.instance.setRoomPresence(
      roomId: widget.roomId,
      roomTitle: widget.roomTitle,
      userEmail: email,
      userDisplayName: email.split('@').first,
      online: online,
    );
  }

  @override
  void initState() {
    super.initState();
    RoomService.instance.ensureRoomLoaded(widget.roomId);
    _setCurrentUserPresence(true);
  }

  @override
  void dispose() {
    _setCurrentUserPresence(false);
    _messageController.dispose();
    _messagesScrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final email = AppAuthService.instance.currentUserEmail;
    if (email == null) {
      return;
    }

    final text = _messageController.text.trim();
    if (text.isEmpty) {
      return;
    }

    _messageController.clear();

    // Show typing indicator
    setState(() {
      _isTyping = true;
    });

    await Future.delayed(const Duration(milliseconds: 300));

    await RoomService.instance.sendMessage(
      roomId: widget.roomId,
      text: text,
      senderEmail: email,
      senderName: email.split('@').first,
    );

    setState(() {
      _isTyping = false;
    });

    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final email = AppAuthService.instance.currentUserEmail;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF0D4A5C),
        title: Text(
          'Room chat',
          style: AppTypography.headlineSmall.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Open video call',
            icon: const Icon(Icons.videocam_outlined, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RoomVideoCallPage(
                    roomId: widget.roomId,
                    roomTitle: widget.roomTitle,
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Copy invite link',
            icon: const Icon(Icons.share_outlined, color: Colors.white),
            onPressed: () async {
              await VideoCallService.instance.copyInviteLink(widget.roomId);
              if (!context.mounted) {
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Invite link copied! 🎉'),
                  backgroundColor: Color(0xFF06D6A0),
                ),
              );
            },
          ),
        ],
      ),
      body: email == null
          ? const Center(child: Text('Please sign in again.'))
          : Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFF8FAFB), Color(0xFFEFF6F8)],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Professional Header Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF0D4A5C),
                            const Color(0xFF1B6B82),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF0D4A5C,
                            ).withValues(alpha: 0.15),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                widget.roomTitle,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              AnimatedBuilder(
                                animation: RoomService.instance,
                                builder: (context, _) {
                                  final members = RoomService.instance
                                      .getMembers(widget.roomId);
                                  return Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF06D6A0),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${members.length} Scholars Online',
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF06D6A0),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.school_outlined,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Students List
                    AnimatedBuilder(
                      animation: RoomService.instance,
                      builder: (context, _) {
                        final students = RoomService.instance.getMembers(
                          widget.roomId,
                        );
                        final messages = RoomService.instance.getMessages(
                          widget.roomId,
                        );

                        return Expanded(
                          child: Column(
                            children: [
                              // Online Scholars
                              SizedBox(
                                height: 100,
                                child: students.isEmpty
                                    ? Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFE0E7FF),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            'Waiting for scholars to join...',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey[600],
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      )
                                    : ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: students.length,
                                        separatorBuilder: (context, index) =>
                                            const SizedBox(width: 12),
                                        itemBuilder: (context, index) {
                                          final student = students[index];
                                          final colors = [
                                            const Color(0xFF0D4A5C),
                                            const Color(0xFF1B6B82),
                                            const Color(0xFF06D6A0),
                                            const Color(0xFF118AB2),
                                            const Color(0xFF073B4C),
                                          ];
                                          final bgColor =
                                              colors[index % colors.length];

                                          return StaggeredListItem(
                                            delay: Duration(
                                              milliseconds: 50 * index,
                                            ),
                                            child: Container(
                                              width: 88,
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    bgColor,
                                                    bgColor.withValues(
                                                      alpha: 0.8,
                                                    ),
                                                  ],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                                border: Border.all(
                                                  color: student.online
                                                      ? const Color(0xFF06D6A0)
                                                      : Colors.grey[300]!,
                                                  width: 2.5,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: bgColor.withValues(
                                                      alpha: 0.2,
                                                    ),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 4),
                                                  ),
                                                ],
                                              ),
                                              child: Padding(
                                                padding: const EdgeInsets.all(
                                                  10,
                                                ),
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Stack(
                                                      alignment:
                                                          Alignment.bottomRight,
                                                      children: <Widget>[
                                                        CircleAvatar(
                                                          radius: 20,
                                                          backgroundColor:
                                                              Colors.white,
                                                          child: Text(
                                                            student.name
                                                                .substring(0, 1)
                                                                .toUpperCase(),
                                                            style: TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              fontSize: 18,
                                                              color: bgColor,
                                                            ),
                                                          ),
                                                        ),
                                                        Container(
                                                          width: 14,
                                                          height: 14,
                                                          decoration: BoxDecoration(
                                                            color:
                                                                student.online
                                                                ? const Color(
                                                                    0xFF06D6A0,
                                                                  )
                                                                : Colors.grey,
                                                            shape:
                                                                BoxShape.circle,
                                                            border: Border.all(
                                                              color:
                                                                  Colors.white,
                                                              width: 2,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      student.name.split(
                                                        ' ',
                                                      )[0],
                                                      textAlign:
                                                          TextAlign.center,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                              ),
                              const SizedBox(height: 16),
                              // Messages Area
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.08,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: messages.isEmpty
                                      ? Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons
                                                    .chat_bubble_outline_outlined,
                                                size: 48,
                                                color: Colors.grey[400],
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                'Start the conversation',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                'Be the first to break the ice!',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.grey[500],
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : ListView.builder(
                                          controller: _messagesScrollController,
                                          padding: const EdgeInsets.all(16),
                                          itemCount:
                                              messages.length +
                                              (_isTyping ? 1 : 0),
                                          itemBuilder: (context, index) {
                                            // Show typing indicator at bottom
                                            if (_isTyping &&
                                                index == messages.length) {
                                              return Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 8,
                                                    ),
                                                child: Row(
                                                  children: <Widget>[
                                                    const SizedBox(
                                                      width: 30,
                                                      height: 20,
                                                      child: BounceAnimation(
                                                        duration: Duration(
                                                          milliseconds: 600,
                                                        ),
                                                        child: Text(
                                                          '•',
                                                          style: TextStyle(
                                                            fontSize: 16,
                                                            color: Color(
                                                              0xFF06D6A0,
                                                            ),
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            }

                                            final message = messages[index];
                                            final alignment =
                                                message.isCurrentUser
                                                ? Alignment.centerRight
                                                : Alignment.centerLeft;
                                            final bubbleGradient =
                                                message.isCurrentUser
                                                ? [
                                                    const Color(0xFF0D4A5C),
                                                    const Color(0xFF1B6B82),
                                                  ]
                                                : [
                                                    const Color(0xFFF0F5F7),
                                                    const Color(0xFFEFF6F8),
                                                  ];
                                            final textColor =
                                                message.isCurrentUser
                                                ? Colors.white
                                                : const Color(0xFF073B4C);

                                            return StaggeredListItem(
                                              delay: Duration(
                                                milliseconds: 30 * index,
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    message.isCurrentUser
                                                    ? CrossAxisAlignment.end
                                                    : CrossAxisAlignment.start,
                                                children: <Widget>[
                                                  // Sender name
                                                  if (!message.isCurrentUser)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            left: 8,
                                                            bottom: 6,
                                                          ),
                                                      child: Text(
                                                        message.senderName,
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color:
                                                              Colors.grey[600],
                                                        ),
                                                      ),
                                                    ),
                                                  Align(
                                                    alignment: alignment,
                                                    child: ConstrainedBox(
                                                      constraints:
                                                          const BoxConstraints(
                                                            maxWidth: 320,
                                                          ),
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 16,
                                                              vertical: 12,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          gradient: LinearGradient(
                                                            colors:
                                                                bubbleGradient,
                                                          ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                18,
                                                              ),
                                                          boxShadow: [
                                                            BoxShadow(
                                                              color: Colors
                                                                  .black
                                                                  .withValues(
                                                                    alpha: 0.06,
                                                                  ),
                                                              blurRadius: 4,
                                                              offset:
                                                                  const Offset(
                                                                    0,
                                                                    2,
                                                                  ),
                                                            ),
                                                          ],
                                                        ),
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              message
                                                                  .isCurrentUser
                                                              ? CrossAxisAlignment
                                                                    .end
                                                              : CrossAxisAlignment
                                                                    .start,
                                                          children: <Widget>[
                                                            // Display image if attached
                                                            if (message
                                                                    .imageBase64 !=
                                                                null)
                                                              GestureDetector(
                                                                onTap: () {
                                                                  // Open full-screen image viewer
                                                                  showDialog(
                                                                    context:
                                                                        context,
                                                                    builder: (context) => Dialog.fullscreen(
                                                                      child: Scaffold(
                                                                        appBar: AppBar(
                                                                          backgroundColor:
                                                                              Colors.black,
                                                                          elevation:
                                                                              0,
                                                                          leading: IconButton(
                                                                            icon: const Icon(
                                                                              Icons.close,
                                                                              color: Colors.white,
                                                                            ),
                                                                            onPressed: () => Navigator.pop(
                                                                              context,
                                                                            ),
                                                                          ),
                                                                          title: const Text(
                                                                            'Image',
                                                                            style: TextStyle(
                                                                              color: Colors.white,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                        backgroundColor:
                                                                            Colors.black,
                                                                        body: Center(
                                                                          child: InteractiveViewer(
                                                                            minScale:
                                                                                0.5,
                                                                            maxScale:
                                                                                4,
                                                                            child: Image.memory(
                                                                              base64Decode(
                                                                                message.imageBase64!,
                                                                              ),
                                                                              fit: BoxFit.contain,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  );
                                                                },
                                                                child: Container(
                                                                  margin:
                                                                      const EdgeInsets.only(
                                                                        bottom:
                                                                            8,
                                                                      ),
                                                                  width: 240,
                                                                  height: 240,
                                                                  decoration: BoxDecoration(
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                          12,
                                                                        ),
                                                                    color: Colors
                                                                        .grey[200],
                                                                  ),
                                                                  child: Stack(
                                                                    fit: StackFit
                                                                        .expand,
                                                                    children: [
                                                                      Image.memory(
                                                                        base64Decode(
                                                                          message
                                                                              .imageBase64!,
                                                                        ),
                                                                        fit: BoxFit
                                                                            .cover,
                                                                      ),
                                                                      // Overlay indicator on hover
                                                                      Container(
                                                                        color: Colors
                                                                            .black
                                                                            .withValues(
                                                                              alpha: 0,
                                                                            ),
                                                                        child: Center(
                                                                          child: Container(
                                                                            padding: const EdgeInsets.all(
                                                                              8,
                                                                            ),
                                                                            decoration: BoxDecoration(
                                                                              color: Colors.black.withValues(
                                                                                alpha: 0.6,
                                                                              ),
                                                                              borderRadius: BorderRadius.circular(
                                                                                8,
                                                                              ),
                                                                            ),
                                                                            child: const Icon(
                                                                              Icons.zoom_in,
                                                                              color: Colors.white,
                                                                              size: 24,
                                                                            ),
                                                                          ),
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                              ),
                                                            // Display file if attached
                                                            if (message.fileBase64 !=
                                                                    null &&
                                                                message.fileName !=
                                                                    null)
                                                              Container(
                                                                margin:
                                                                    const EdgeInsets.only(
                                                                      bottom: 8,
                                                                    ),
                                                                padding:
                                                                    const EdgeInsets.all(
                                                                      12,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        8,
                                                                      ),
                                                                  color: Colors
                                                                      .white
                                                                      .withValues(
                                                                        alpha:
                                                                            0.2,
                                                                      ),
                                                                ),
                                                                child: Row(
                                                                  mainAxisSize:
                                                                      MainAxisSize
                                                                          .min,
                                                                  children: [
                                                                    Icon(
                                                                      Icons
                                                                          .insert_drive_file_outlined,
                                                                      color:
                                                                          textColor,
                                                                      size: 20,
                                                                    ),
                                                                    const SizedBox(
                                                                      width: 8,
                                                                    ),
                                                                    Flexible(
                                                                      child: Text(
                                                                        message
                                                                            .fileName!,
                                                                        maxLines:
                                                                            1,
                                                                        overflow:
                                                                            TextOverflow.ellipsis,
                                                                        style: TextStyle(
                                                                          fontSize:
                                                                              12,
                                                                          color:
                                                                              textColor,
                                                                          fontWeight:
                                                                              FontWeight.w500,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            Text(
                                                              message.text,
                                                              style: TextStyle(
                                                                fontSize: 14,
                                                                color:
                                                                    textColor,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                              height: 6,
                                                            ),
                                                            Row(
                                                              mainAxisSize:
                                                                  MainAxisSize
                                                                      .min,
                                                              children: <Widget>[
                                                                Text(
                                                                  _formatTime(
                                                                    message
                                                                        .createdAt,
                                                                  ),
                                                                  style: TextStyle(
                                                                    fontSize:
                                                                        11,
                                                                    color: textColor
                                                                        .withValues(
                                                                          alpha:
                                                                              0.6,
                                                                        ),
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w400,
                                                                  ),
                                                                ),
                                                                if (message
                                                                    .isCurrentUser) ...<
                                                                  Widget
                                                                >[
                                                                  const SizedBox(
                                                                    width: 4,
                                                                  ),
                                                                  Icon(
                                                                    Icons
                                                                        .done_all,
                                                                    size: 13,
                                                                    color: textColor
                                                                        .withValues(
                                                                          alpha:
                                                                              0.6,
                                                                        ),
                                                                  ),
                                                                ],
                                                              ],
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    // Professional Message Input
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: const Color(0xFF0D4A5C).withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Attachment button (image & file picker)
                          IconButton(
                            onPressed: _showAttachmentOptions,
                            icon: const Icon(Icons.add_circle_outline),
                            color: Colors.grey[600],
                            splashRadius: 20,
                            tooltip: 'Share image or file',
                          ),
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _sendMessage(),
                              maxLines: null,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF073B4C),
                              ),
                              decoration: InputDecoration(
                                hintText: 'Share your thoughts...',
                                hintStyle: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                  fontWeight: FontWeight.w400,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 8,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: _sendMessage,
                            child: Container(
                              margin: const EdgeInsets.all(6),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF0D4A5C),
                                    Color(0xFF1B6B82),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF0D4A5C,
                                    ).withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.send_rounded,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
