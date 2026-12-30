import 'dart:io';

import 'package:cornercut/core/theme/app_theme.dart';
import 'package:cornercut/core/widgets/glass_panel.dart';
import 'package:cornercut/data/models/profile.dart';
import 'package:cornercut/data/repositories/database_providers.dart';
import 'package:cornercut/data/repositories/profile_repository.dart';
import 'package:cornercut/features/profile/profile_providers.dart';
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
    final rawUsername = _usernameController.text;
    final normalized =
        rawUsername.trim().isEmpty ? '' : normalizeUsername(rawUsername);
    final handleError = validateUsernameFormat(normalized, allowEmpty: true);
    if (handleError != null) {
      setState(() => _errorMessage = handleError);
      return;
    }
    setState(() {
      _errorMessage = null;
      _isBusy = true;
    });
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
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.space24,
      ),
      child: GlassPanel(
        borderRadius: AppTheme.sheetRadius,
        blur: true,
        mintBottomRim: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Edit profile', style: AppTheme.titleStyle),
            const SizedBox(height: AppTheme.space16),

            // Banner preview + actions
            GlassPanel(
              borderRadius: 14,
              diagonalSheen: false,
              height: 86,
              child: hasBanner
                  ? Image.file(
                      File(bannerPath),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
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

            // Avatar preview with luminous mint halo ring
            Center(
              child: Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xCC9AFCE0),
                      AppTheme.primary,
                      Color(0x9900B87A),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.28),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Color(0xFF0A0D0E),
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: AppTheme.space32 - 2,
                    backgroundColor: AppTheme.elevated,
                    backgroundImage:
                        hasAvatar ? FileImage(File(avatarPath)) : null,
                    child: hasAvatar
                        ? null
                        : Text(profile.initial, style: AppTheme.titleStyle),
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
              decoration: glassInputDecoration(labelText: 'Display name'),
            ),
            const SizedBox(height: AppTheme.space12),

            // Username (@handle)
            TextField(
              controller: _usernameController,
              style: AppTheme.monoBodyStyle.copyWith(fontSize: 15),
              decoration: glassInputDecoration(
                labelText: 'Username',
                prefixText: '@',
                prefixStyle: AppTheme.monoBodyStyle.copyWith(
                  color: AppTheme.primary,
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
                  child: GlassActionButton(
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
      ),
    );
  }
}
