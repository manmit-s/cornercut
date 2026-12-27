import 'dart:io';

import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/data/models/profile.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:chronospin/features/profile/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Dialog for editing the local profile's display name and avatar photo.
class EditProfileDialog extends ConsumerStatefulWidget {
  final Profile initialProfile;

  const EditProfileDialog({
    super.key,
    required this.initialProfile,
  });

  @override
  ConsumerState<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends ConsumerState<EditProfileDialog> {
  late final TextEditingController _nameController;
  String? _errorMessage;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialProfile.displayName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    try {
      final path =
          await ref.read(avatarPickerServiceProvider).pickImageFromGallery();
      if (path == null) {
        return;
      }
      final error =
          await ref.read(profileRepositoryProvider).updateAvatar(path);
      if (mounted && error != null) {
        setState(() => _errorMessage = error);
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _removePhoto() async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      await ref.read(profileRepositoryProvider).updateAvatar(null);
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _saveName() async {
    if (_isBusy) {
      return;
    }
    setState(() => _isBusy = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateDisplayName(_nameController.text);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile =
        ref.watch(profileStreamProvider).value ?? widget.initialProfile;
    final avatarPath = profile.avatarPath;
    final hasAvatar = avatarPath != null && File(avatarPath).existsSync();

    return Dialog(
      backgroundColor: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Edit profile', style: AppTheme.titleStyle),
            const SizedBox(height: AppTheme.space16),
            Center(
              child: CircleAvatar(
                radius: AppTheme.space32,
                backgroundColor: AppTheme.surfaceRaised,
                backgroundImage:
                    hasAvatar ? FileImage(File(avatarPath)) : null,
                child: hasAvatar
                    ? null
                    : Text(profile.initial, style: AppTheme.titleStyle),
              ),
            ),
            const SizedBox(height: AppTheme.space16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: _isBusy ? null : _pickPhoto,
                  child: const Text('Choose photo'),
                ),
                if (hasAvatar) ...[
                  const SizedBox(width: AppTheme.space8),
                  TextButton(
                    onPressed: _isBusy ? null : _removePhoto,
                    child: Text(
                      'Remove photo',
                      style: AppTheme.labelStyle.copyWith(
                        color: AppTheme.holding,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppTheme.space8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: AppTheme.labelStyle.copyWith(color: AppTheme.holding),
              ),
            ],
            const SizedBox(height: AppTheme.space16),
            TextField(
              controller: _nameController,
              style: AppTheme.bodyStyle,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Name',
                labelStyle: AppTheme.labelStyle,
                filled: true,
                fillColor: AppTheme.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.cornerRadius),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed:
                        _isBusy ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppTheme.space8),
                Expanded(
                  child: ChunkyButton(
                    height: AppTheme.minTouchTarget,
                    onPressed: _isBusy ? null : _saveName,
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
