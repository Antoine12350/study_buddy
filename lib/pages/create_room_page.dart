import 'package:flutter/material.dart';

import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import '../services/room_service.dart';
import '../services/user_profile_service.dart';
import '../utils/animated_widgets.dart';

class CreateRoomPage extends StatefulWidget {
  const CreateRoomPage({super.key});

  @override
  State<CreateRoomPage> createState() => _CreateRoomPageState();
}

class _CreateRoomPageState extends State<CreateRoomPage> {
  late final TextEditingController _roomNameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _categoryController;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _roomNameController = TextEditingController();
    _descriptionController = TextEditingController();
    _categoryController = TextEditingController();
  }

  @override
  void dispose() {
    _roomNameController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  bool _isValidForm() {
    return _roomNameController.text.trim().isNotEmpty &&
        _descriptionController.text.trim().isNotEmpty &&
        _categoryController.text.trim().isNotEmpty;
  }

  Future<void> _createRoom() async {
    if (!_isValidForm()) {
      setState(() => _errorMessage = 'Please fill in all fields');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final currentEmail = AppAuthService.instance.currentUserEmail;
      if (currentEmail == null) {
        setState(
          () => _errorMessage = 'You must be logged in to create a room',
        );
        return;
      }

      final profile = UserProfileService.instance.getProfile(currentEmail);
      final displayName = profile?.name ?? currentEmail.split('@').first;

      final roomId = await RoomService.instance.createRoom(
        title: _roomNameController.text.trim(),
        description: _descriptionController.text.trim(),
        creatorEmail: currentEmail,
        creatorName: displayName,
      );

      if (mounted) {
        if (roomId != null) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Room "${_roomNameController.text.trim()}" created successfully!',
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          setState(
            () => _errorMessage = 'A room with this name already exists',
          );
        }
      }
    } catch (e) {
      setState(() => _errorMessage = 'Failed to create room: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Study Room'),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Start Your Study Room',
              style: AppTypography.headlineLarge.copyWith(
                color: AppColors.deepGreen,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Create a space for collaborative learning',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AnimatedFormField(
              controller: _roomNameController,
              label: 'Room Name',
              hintText: 'e.g., Advanced Calculus Study Group',
              onChanged: (_) => setState(() => _errorMessage = null),
            ),
            const SizedBox(height: AppSpacing.lg),
            AnimatedFormField(
              controller: _descriptionController,
              label: 'Description',
              hintText: 'What is this room about?',
              maxLines: 3,
              onChanged: (_) => setState(() => _errorMessage = null),
            ),
            const SizedBox(height: AppSpacing.lg),
            AnimatedFormField(
              controller: _categoryController,
              label: 'Category/Subject',
              hintText: 'e.g., Mathematics, Science, Language',
              onChanged: (_) => setState(() => _errorMessage = null),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_errorMessage != null) ...<Widget>[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.1),
                  border: Border.all(color: AppColors.danger),
                  borderRadius: BorderRadius.circular(AppSpacing.md),
                ),
                child: Text(
                  _errorMessage!,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.danger,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            AnimatedLoadingButton(
              onPressed: _createRoom,
              label: 'Create Room',
              isLoading: _isLoading,
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isLoading
                    ? null
                    : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
                label: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
