import 'dart:io';

import 'package:chronospin/core/theme/app_theme.dart';
import 'package:chronospin/core/widgets/chunky_button.dart';
import 'package:chronospin/data/models/profile.dart';
import 'package:chronospin/data/repositories/database_providers.dart';
import 'package:chronospin/features/profile/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Dialog for editing banner photo, avatar (PFP), display name, and `@username`.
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
  late final TextEditingController _usernameController;
  String? _errorMessage;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialProfile.displayName);
    _usernameController =
        TextEditingController(text: widget.initialProfile.username);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto({required bool isBanner}) async {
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
      final repo = ref.read(profileRepositoryProvider);
      final error =
          isBanner ? await repo.updateBanner(path) : await repo.updateAvatar(path);
      if (mounted && error != null) {
        setState(() => _errorMessage = error);
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _removePhoto({required bool isBanner}) async {
    if (_isBusy) {
      return;
    }
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      final repo = ref.read(profileRepositoryProvider);
      if (isBanner) {
        await repo.updateBanner(null);
      } else {
        await repo.updateAvatar(null);
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_isBusy) {
      return;
    }
    setState(() => _isBusy = true);
    try {
      await ref.read(profileRepositoryProvider).updateProfileDetails(
            displayName: _nameController.text,
            username: _usernameController.text,
          );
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
    final bannerPath = profile.bannerPath;
    final hasBanner = bannerPath != null && File(bannerPath).existsSync();

    return Dialog(
      backgroundColor: AppTheme.surface,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.space24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.sheetRadius),
        side: const BorderSide(color: AppTheme.borderStrong, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Edit profile', style: AppTheme.titleStyle),
            const SizedBox(height: AppTheme.space16),

            // Banner preview + actions
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
              child: Container(
                height: 82,
                decoration: BoxDecoration(
                  color: AppTheme.bg,
                  border: Border.all(color: AppTheme.border, width: 1),
                  borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                ),
                child: hasBanner
                    ? Image.file(
                        File(bannerPath),
                        fit: BoxFit.cover,
                        width: double.infinity,
                      )
                    : Center(
                        child: Text(
                          'No banner photo',
                          style: AppTheme.labelStyle.copyWith(
                            color: AppTheme.textTertiary,
                            fontSize: 12,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: AppTheme.space4),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppTheme.space8,
              children: [
                TextButton(
                  onPressed:
                      _isBusy ? null : () => _pickPhoto(isBanner: true),
                  child: const Text('Choose banner'),
                ),
                if (hasBanner)
                  TextButton(
                    onPressed:
                        _isBusy ? null : () => _removePhoto(isBanner: true),
                    child: Text(
                      'Remove banner',
                      style: AppTheme.labelStyle.copyWith(
                        color: AppTheme.duel,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppTheme.space8),

            // Avatar preview + actions
            Center(
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.borderStrong, width: 1),
                ),
                child: CircleAvatar(
                  radius: AppTheme.space32,
                  backgroundColor: AppTheme.elevated,
                  backgroundImage:
                      hasAvatar ? FileImage(File(avatarPath)) : null,
                  child: hasAvatar
                      ? null
                      : Text(profile.initial, style: AppTheme.titleStyle),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space4),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppTheme.space8,
              children: [
                TextButton(
                  onPressed:
                      _isBusy ? null : () => _pickPhoto(isBanner: false),
                  child: const Text('Choose photo'),
                ),
                if (hasAvatar)
                  TextButton(
                    onPressed:
                        _isBusy ? null : () => _removePhoto(isBanner: false),
                    child: Text(
                      'Remove photo',
                      style: AppTheme.labelStyle.copyWith(
                        color: AppTheme.duel,
                      ),
                    ),
                  ),
              ],
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppTheme.space8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: AppTheme.labelStyle.copyWith(color: AppTheme.duel),
              ),
            ],
            const SizedBox(height: AppTheme.space12),

            // Display name
            TextField(
              controller: _nameController,
              style: AppTheme.bodyStyle,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Display name',
                labelStyle: AppTheme.labelStyle,
                filled: true,
                fillColor: AppTheme.bg,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                  borderSide: const BorderSide(color: AppTheme.border, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                  borderSide: const BorderSide(
                    color: AppTheme.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.space12),

            // Username (@handle)
            TextField(
              controller: _usernameController,
              style: AppTheme.monoBodyStyle.copyWith(fontSize: 15),
              decoration: InputDecoration(
                labelText: 'Username',
                labelStyle: AppTheme.labelStyle,
                prefixText: '@',
                prefixStyle: AppTheme.monoBodyStyle.copyWith(
                  color: AppTheme.primary,
                ),
                filled: true,
                fillColor: AppTheme.bg,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                  borderSide: const BorderSide(color: AppTheme.border, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                  borderSide: const BorderSide(
                    color: AppTheme.primary,
                    width: 1.5,
                  ),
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
                    onPressed: _isBusy ? null : _saveProfile,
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
