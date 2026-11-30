import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../controllers/auth_controller.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _bioController = TextEditingController();
  final _displayNameController = TextEditingController();
  Uint8List? _avatarBytes;
  String? _avatarFileName;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authStateProvider).value;
    if (user != null) {
      _displayNameController.text = user.displayName;
      _bioController.text = user.bio ?? '';
    }
  }

  @override
  void dispose() {
    _bioController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    try {
      final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (image != null) {
        final bytes = await image.readAsBytes();
        if (mounted) {
          setState(() {
            _avatarBytes = bytes;
            _avatarFileName = image.name;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _handleSave() async {
    setState(() => _isLoading = true);
    try {
      await ref.read(authStateProvider.notifier).updateProfile(
            displayName: _displayNameController.text.trim(),
            bio: _bioController.text.trim(),
            avatarBytes: _avatarBytes,
            avatarFileName: _avatarFileName,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated!'),
            backgroundColor: AppColors.success,
          ),
        );
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/home');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile update: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final existingAvatarUrl = (user?.avatarUrl != null && user!.avatarUrl!.isNotEmpty)
        ? AppConfig.buildMediaUrl(user.avatarUrl)
        : null;
    final ImageProvider? avatarImage = _avatarBytes != null
        ? MemoryImage(_avatarBytes!)
        : (existingAvatarUrl != null ? NetworkImage(existingAvatarUrl) : null);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: context.canPop()
          ? AppBar(
              backgroundColor: AppColors.background,
              leading: IconButton(
                icon: const Icon(LucideIcons.arrowLeft, size: 20),
                onPressed: () => context.pop(),
              ),
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Personalize Your Sanctuary',
                style: AppTypography.displayMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Set your avatar and a few words about what brings you here.',
                style: AppTypography.bodyMedium,
              ),
              const SizedBox(height: 32),
              // Avatar selector
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSecondary,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.borderStrong, width: 1.5),
                          image: avatarImage != null
                              ? DecorationImage(
                                  image: avatarImage,
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: avatarImage == null
                            ? const Center(
                                child: Icon(
                                  LucideIcons.user,
                                  size: 40,
                                  color: AppColors.textTertiary,
                                ),
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.background, width: 2),
                          ),
                          child: const Icon(
                            LucideIcons.camera,
                            size: 16,
                            color: AppColors.textInverse,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),
              AppTextField(
                controller: _displayNameController,
                label: 'Display Name',
                hintText: 'How companions will know you',
                prefixIcon: const Icon(LucideIcons.user, size: 18, color: AppColors.textTertiary),
              ),
              const SizedBox(height: 20),
              AppTextField(
                controller: _bioController,
                label: 'Personal Note / Bio',
                hintText: 'A quiet phrase or reminder to yourself...',
                maxLines: 3,
                maxLength: 180,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 40),
                  child: Icon(LucideIcons.quote, size: 18, color: AppColors.textTertiary),
                ),
              ),
              const SizedBox(height: 36),
              AppButton(
                text: 'Enter Sanctuary',
                onPressed: _handleSave,
                isLoading: _isLoading,
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/home'),
                  child: Text(
                    'Skip for now',
                    style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
