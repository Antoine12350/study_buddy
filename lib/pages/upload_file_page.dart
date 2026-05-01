import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import '../services/file_service.dart';
import '../services/user_profile_service.dart';
import '../utils/animated_widgets.dart';

/// Wrapper class to handle file data across web and native platforms
class SelectedFileData {
  final String filename;
  final String filePath;
  final int fileSize;
  final List<int>? fileBytes; // For web
  final File? file; // For native

  SelectedFileData({
    required this.filename,
    required this.filePath,
    required this.fileSize,
    this.fileBytes,
    this.file,
  });

  bool get isWeb => fileBytes != null;
}

class UploadFilePage extends StatefulWidget {
  const UploadFilePage({super.key});

  @override
  State<UploadFilePage> createState() => _UploadFilePageState();
}

class _UploadFilePageState extends State<UploadFilePage> {
  SelectedFileData? _selectedFileData;
  bool _isUploading = false;
  String? _errorMessage;
  String? _successMessage;

  Future<void> _pickFile() async {
    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final pickedFile = result.files.first;

        if (kIsWeb) {
          // On web, use bytes
          if (pickedFile.bytes != null) {
            if (mounted) {
              setState(() {
                _selectedFileData = SelectedFileData(
                  filename: pickedFile.name,
                  filePath: pickedFile.name,
                  fileSize: pickedFile.bytes?.length ?? 0,
                  fileBytes: pickedFile.bytes,
                );
                _errorMessage = null;
              });
            }
          } else {
            if (mounted) {
              setState(() {
                _errorMessage = 'Could not access file data';
              });
            }
          }
        } else {
          // On native, read file and get bytes
          if (pickedFile.path != null) {
            try {
              final file = File(pickedFile.path!);
              final fileSize = await file.length();
              final fileBytes = await file.readAsBytes();

              if (mounted) {
                setState(() {
                  _selectedFileData = SelectedFileData(
                    filename: pickedFile.name,
                    filePath: pickedFile.path!,
                    fileSize: fileSize,
                    file: file,
                    fileBytes: fileBytes,
                  );
                  _errorMessage = null;
                });
              }
            } catch (e) {
              if (mounted) {
                setState(() {
                  _errorMessage = 'Error reading file: ${e.toString()}';
                });
              }
            }
          } else {
            if (mounted) {
              setState(() {
                _errorMessage = 'Could not access file path';
              });
            }
          }
        }
      } else {
        // User cancelled
        if (mounted) {
          setState(() {
            _errorMessage = null;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error picking file: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _uploadFile() async {
    if (_selectedFileData == null) {
      setState(() => _errorMessage = 'Please select a file first');
      return;
    }

    // For native, verify file still exists
    if (!_selectedFileData!.isWeb && _selectedFileData!.file != null) {
      if (!await _selectedFileData!.file!.exists()) {
        setState(() => _errorMessage = 'Selected file no longer exists');
        return;
      }
    }

    setState(() {
      _isUploading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final currentEmail = AppAuthService.instance.currentUserEmail;
      if (currentEmail == null) {
        if (mounted) {
          setState(
            () => _errorMessage = 'You must be logged in to upload files',
          );
        }
        return;
      }

      final profile = UserProfileService.instance.getProfile(currentEmail);
      final displayName = profile?.name ?? currentEmail.split('@').first;

      final success = await FileService.instance.uploadFile(
        filename: _selectedFileData!.filename,
        uploaderEmail: currentEmail,
        uploaderName: displayName,
        fileSize: _selectedFileData!.fileSize,
        filePath: _selectedFileData!.filePath,
        fileBytes: _selectedFileData!.fileBytes,
      );

      if (mounted) {
        if (success) {
          setState(() {
            _successMessage = 'File uploaded successfully!';
            _selectedFileData = null;
          });

          await Future.delayed(const Duration(seconds: 2));
          if (mounted) {
            Navigator.of(context).pop();
          }
        } else {
          setState(
            () => _errorMessage =
                'Failed to upload file. Check console logs for details.',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Upload error: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload File'),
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
              'Share Files with Scholars',
              style: AppTypography.headlineLarge.copyWith(
                color: AppColors.deepGreen,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Upload study materials, notes, or resources for everyone',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            // File Selection Section
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.mint,
                  width: 2,
                  style: BorderStyle.solid,
                ),
                borderRadius: BorderRadius.circular(AppSpacing.lg),
              ),
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.cloud_upload_outlined,
                    size: 64,
                    color: AppColors.deepGreen,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_selectedFileData != null) ...<Widget>[
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.1),
                        border: Border.all(color: AppColors.success),
                        borderRadius: BorderRadius.circular(AppSpacing.md),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                _getFileIcon(_selectedFileData!.filename),
                                color: AppColors.success,
                                size: 28,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      _selectedFileData!.filename,
                                      style: AppTypography.bodyMedium.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      'Size: ${FileService.instance.formatFileSize(_selectedFileData!.fileSize)}',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ElevatedButton.icon(
                      onPressed: _isUploading ? null : _pickFile,
                      icon: const Icon(Icons.edit),
                      label: const Text('Choose Different File'),
                    ),
                  ] else ...<Widget>[
                    ElevatedButton.icon(
                      onPressed: _isUploading ? null : _pickFile,
                      icon: const Icon(Icons.folder_open),
                      label: const Text('Select File from Device'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.deepGreen,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Pick any file from your device to share',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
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
            if (_successMessage != null) ...<Widget>[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  border: Border.all(color: AppColors.success),
                  borderRadius: BorderRadius.circular(AppSpacing.md),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.check_circle, color: AppColors.success),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        _successMessage!,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            AnimatedLoadingButton(
              onPressed: _selectedFileData == null || _isUploading
                  ? null
                  : _uploadFile,
              label: 'Upload File',
              isLoading: _isUploading,
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isUploading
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

  IconData _getFileIcon(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    if (['pdf'].contains(ext)) return Icons.picture_as_pdf;
    if (['doc', 'docx', 'txt'].contains(ext)) return Icons.description;
    if (['jpg', 'jpeg', 'png', 'gif'].contains(ext)) return Icons.image;
    if (['mp4', 'avi', 'mov'].contains(ext)) return Icons.video_file;
    if (['mp3', 'wav'].contains(ext)) return Icons.audio_file;
    if (['xls', 'xlsx', 'csv'].contains(ext)) return Icons.table_chart;
    return Icons.file_present;
  }
}
