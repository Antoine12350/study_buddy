import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/router/app_routes.dart';
import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import '../services/image_picker_service.dart';
import '../services/user_profile_service.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({
    super.key,
    this.initialName,
    this.initialSchool,
    this.initialSubjects,
  });

  final String? initialName;
  final String? initialSchool;
  final List<String>? initialSubjects;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _schoolController = TextEditingController();
  final _subjectsController = TextEditingController();
  bool _isSaving = false;
  File? _selectedImage;
  String? _currentProfilePictureUrl;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.initialName?.trim() ?? '';
    _schoolController.text = widget.initialSchool?.trim() ?? '';
    _subjectsController.text = (widget.initialSubjects ?? const <String>[])
        .join(', ');
    _loadCurrentProfile();
  }

  Future<void> _loadCurrentProfile() async {
    final email = AppAuthService.instance.currentUserEmail;
    if (email != null) {
      final profile = UserProfileService.instance.getProfile(email);
      if (profile != null && mounted) {
        setState(() {
          _currentProfilePictureUrl = profile.profilePictureUrl;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _schoolController.dispose();
    _subjectsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await ImagePickerService().pickImageFromGallery();
    if (file != null && mounted) {
      setState(() {
        _selectedImage = file;
      });
    }
  }

  Future<void> _saveProfile() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    final email = AppAuthService.instance.currentUserEmail;
    if (email == null || email.isEmpty) {
      if (!mounted) {
        return;
      }
      context.goNamed(AppRoutes.loginName);
      return;
    }

    final subjects = _subjectsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    setState(() {
      _isSaving = true;
    });

    String? pictureUrl = _currentProfilePictureUrl;

    // If a new image was selected, create a local file URL
    if (_selectedImage != null) {
      pictureUrl = _selectedImage!.path;
    }

    final success = await UserProfileService.instance.saveProfile(
      email: email,
      name: _nameController.text,
      school: _schoolController.text,
      subjects: subjects,
      profilePictureUrl: pictureUrl,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
    });

    if (!success) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Saved locally. Cloud sync failed, try again later.'),
          ),
        );
    }

    context.goNamed(AppRoutes.dashboardName);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final padding = isMobile ? 16.0 : 32.0;
    final titleFontSize = isMobile ? 24.0 : 32.0;
    final spacing = isMobile ? 12.0 : 16.0;
    final avatarRadius = isMobile ? 50.0 : 70.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Update your profile',
                  style: TextStyle(
                    fontSize: titleFontSize,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: isMobile ? 8 : 12),
                Text(
                  'Keep your dashboard personalized.',
                  style: TextStyle(fontSize: isMobile ? 14 : 16),
                ),
                SizedBox(height: isMobile ? 20 : 28),
                // Profile Picture Section
                Text(
                  'Profile Picture',
                  style: AppTypography.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontSize: isMobile ? 14 : 16,
                  ),
                ),
                SizedBox(height: isMobile ? 12 : 16),
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _isSaving ? null : _pickImage,
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.mint, width: 2),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: CircleAvatar(
                            radius: avatarRadius,
                            backgroundColor: AppColors.mint.withValues(
                              alpha: 0.2,
                            ),
                            backgroundImage: _selectedImage != null
                                ? FileImage(_selectedImage!)
                                : (_currentProfilePictureUrl != null
                                      ? FileImage(
                                          File(_currentProfilePictureUrl!),
                                        )
                                      : null),
                            child:
                                _selectedImage == null &&
                                    _currentProfilePictureUrl == null
                                ? Icon(
                                    Icons.camera_alt,
                                    size: avatarRadius * 0.5,
                                    color: AppColors.deepGreen,
                                  )
                                : null,
                          ),
                        ),
                      ),
                      SizedBox(height: isMobile ? 12 : 16),
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : _pickImage,
                        icon: const Icon(Icons.image_outlined),
                        label: Text(
                          'Change Picture',
                          style: TextStyle(fontSize: isMobile ? 14 : 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.deepGreen,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isMobile ? 20 : 28),
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Enter your full name.';
                    }
                    return null;
                  },
                ),
                SizedBox(height: spacing),
                TextFormField(
                  controller: _schoolController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'School / University',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'Enter your school name.';
                    }
                    return null;
                  },
                ),
                SizedBox(height: spacing),
                TextFormField(
                  controller: _subjectsController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Subjects (comma separated)',
                    hintText: 'Math, Chemistry, History',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final parts = (value ?? '')
                        .split(',')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList();
                    if (parts.isEmpty) {
                      return 'Add at least one subject.';
                    }
                    return null;
                  },
                ),
                SizedBox(height: isMobile ? 18 : 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveProfile,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: isMobile ? 12 : 14,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                              ),
                            )
                          : Text(
                              'Save changes',
                              style: TextStyle(fontSize: isMobile ? 14 : 16),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
