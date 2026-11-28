import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  @override
  void initState() {
    super.initState();
    // Warm up the cloud server (Render free tier) in the background as soon as user opens app
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(apiClientProvider).warmup();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 768;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isDesktop ? 900 : double.infinity),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 48 : 24,
                  vertical: 32,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Header / Top Nav ──────────────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                                image: const DecorationImage(
                                  image: AssetImage('assets/icon/app_logo.png'),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Between Us',
                                  style: AppTypography.displaySmall.copyWith(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'by Rithik',
                                    style: AppTypography.caption.copyWith(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            if (kIsWeb) ...[
                              TextButton.icon(
                                icon: const Icon(LucideIcons.download, size: 14, color: AppColors.accent),
                                label: Text(
                                  'Get App',
                                  style: AppTypography.button.copyWith(
                                    fontSize: 13,
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                onPressed: () => launchUrl(
                                  Uri.parse(AppConfig.apkDownloadUrl),
                                  mode: LaunchMode.externalApplication,
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            TextButton(
                              onPressed: () => context.push('/login'),
                              child: Text(
                                'Sign In',
                                style: AppTypography.button.copyWith(
                                  fontSize: 14,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            AppButton(
                              text: 'Get Started',
                              onPressed: () => context.push('/register'),
                              variant: AppButtonVariant.primary,
                              height: 38,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 56),

                    // ── Hero Section ──────────────────────────────────────────
                    Center(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSecondary,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(LucideIcons.sparkles, size: 14, color: AppColors.accent),
                                const SizedBox(width: 6),
                                Text(
                                  'A QUIET DIGITAL SANCTUARY',
                                  style: AppTypography.monoMeta.copyWith(
                                    fontSize: 10,
                                    letterSpacing: 1.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.accentSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Your thoughts.\nYour memories.\nYour people.',
                            textAlign: TextAlign.center,
                            style: AppTypography.displayLarge.copyWith(
                              fontSize: isDesktop ? 54 : 36,
                              height: 1.15,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 580),
                            child: Text(
                              'A quiet space to write about life, hold on to memories, and share what matters with the people you trust.',
                              textAlign: TextAlign.center,
                              style: AppTypography.bodyLarge.copyWith(
                                fontSize: isDesktop ? 18 : 16,
                                color: AppColors.textSecondary,
                                height: 1.6,
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            alignment: WrapAlignment.center,
                            children: [
                              SizedBox(
                                width: isDesktop ? 220 : double.infinity,
                                child: AppButton(
                                  text: 'Begin Your Diary',
                                  onPressed: () => context.push('/register'),
                                  variant: AppButtonVariant.primary,
                                ),
                              ),
                              SizedBox(
                                width: isDesktop ? 220 : double.infinity,
                                child: AppButton(
                                  text: 'Sign In to Sanctuary',
                                  onPressed: () => context.push('/login'),
                                  variant: AppButtonVariant.outline,
                                ),
                              ),
                              if (kIsWeb)
                                SizedBox(
                                  width: isDesktop ? 220 : double.infinity,
                                  child: AppButton(
                                    text: 'Get Android APK',
                                    icon: LucideIcons.download,
                                    onPressed: () => launchUrl(
                                      Uri.parse(AppConfig.apkDownloadUrl),
                                      mode: LaunchMode.externalApplication,
                                    ),
                                    variant: AppButtonVariant.outline,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(LucideIcons.shieldCheck, size: 14, color: AppColors.accentSecondary),
                              const SizedBox(width: 6),
                              Text(
                                'Private by default • No algorithms • No vanity metrics',
                                style: AppTypography.monoMeta.copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 64),

                    // ── Product Philosophy Banner ──────────────────────────────
                    AppCard(
                      padding: const EdgeInsets.all(28),
                      backgroundColor: AppColors.surfaceSecondary.withValues(alpha: 0.5),
                      borderColor: AppColors.border,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('THE PHILOSOPHY', style: AppTypography.monoMeta.copyWith(fontSize: 10, letterSpacing: 1.2, color: AppColors.accentSecondary)),
                          const SizedBox(height: 8),
                          Text('Not a social feed. A sacred archive.', style: AppTypography.titleLarge.copyWith(fontSize: 22)),
                          const SizedBox(height: 8),
                          Text(
                            'Between is intentionally crafted without infinite feeds, reels, likes, or follower counts. '
                            'It is built for honest self-reflection and genuine connection with only the few individuals who matter most in your life.',
                            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary, height: 1.6),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 48),

                    // ── Feature 1: Personal Diary ─────────────────────────────
                    _buildFeatureBlock(
                      icon: LucideIcons.bookOpen,
                      tag: 'PERSONAL VOLUME',
                      title: 'Private Diary & Writing Sanctuary',
                      description:
                          'A peaceful, distraction-free writing environment. Pen thoughts, document emotional climates, and keep private drafts that are locked to your eyes only.',
                      bulletPoints: const [
                        'Distraction-free editorial typography',
                        'Emotional climate tags (Calm, Grateful, Joy, Reflective)',
                        'Autosaved cloud drafts & offline synchronization',
                        'Chronological calendar and search archives',
                      ],
                    ),
                    const SizedBox(height: 36),

                    // ── Feature 2: Visual Memories Archive ────────────────────
                    _buildFeatureBlock(
                      icon: LucideIcons.camera,
                      tag: 'VISUAL PRESERVATION',
                      title: 'Intimate Memories & On This Day',
                      description:
                          'Store photos, dates, and stories securely. Revisit past years with "On This Day" moments that warm your heart without algorithmic manipulation.',
                      bulletPoints: const [
                        'High-resolution photo memories and captions',
                        'Chronological archive grouped by month & year',
                        '"On This Day" anniversary reflections',
                        'Secure cloud storage with private access controls',
                      ],
                    ),
                    const SizedBox(height: 36),

                    // ── Feature 3: Private Circle Sharing ─────────────────────
                    _buildFeatureBlock(
                      icon: LucideIcons.users,
                      tag: 'TRUSTED CIRCLE',
                      title: 'Selective, Permission-Based Sharing',
                      description:
                          'Choose exactly who sees each reflection. Share with your entire inner circle or grant access to one specific companion. Revoke sharing at any second.',
                      bulletPoints: const [
                        'Bidirectional companion invitations with username search',
                        'Private, All-Friends, or Selected-Friends sharing toggles',
                        'Gentle emotion reactions (Hug, Warmth, Calm, Heart)',
                        'Strict database Row-Level Security ensuring zero data leaks',
                      ],
                    ),
                    const SizedBox(height: 56),

                    // ── How Between Works ─────────────────────────────────────
                    Text('HOW IT WORKS', style: AppTypography.monoMeta.copyWith(fontSize: 10, letterSpacing: 1.5, color: AppColors.accentSecondary)),
                    const SizedBox(height: 10),
                    Text('Three steps to peace of mind', style: AppTypography.displaySmall.copyWith(fontSize: 26)),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildStepCard('01', 'Write Privately', 'Record your daily reflections, thoughts, and photographs in your personal volume.')),
                        const SizedBox(width: 14),
                        Expanded(child: _buildStepCard('02', 'Form Your Circle', 'Send gentle companion requests by username to only your closest friends or partner.')),
                        const SizedBox(width: 14),
                        Expanded(child: _buildStepCard('03', 'Share Meaning', 'Decide per entry whether to keep it strictly private or share it with trusted circle members.')),
                      ],
                    ),
                    const SizedBox(height: 64),

                    // ── Bottom CTA ────────────────────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(36),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          const Icon(LucideIcons.feather, size: 36, color: AppColors.accent),
                          const SizedBox(height: 16),
                          Text(
                            'Begin your quiet digital archive today.',
                            textAlign: TextAlign.center,
                            style: AppTypography.displayMedium.copyWith(fontSize: 28),
                          ),
                          const SizedBox(height: 10),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 480),
                            child: Text(
                              'Free forever for personal journaling. No ads, no data selling, no tracking.',
                              textAlign: TextAlign.center,
                              style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: isDesktop ? 240 : double.infinity,
                            child: AppButton(
                              text: 'Create Free Account',
                              onPressed: () => context.push('/register'),
                              variant: AppButtonVariant.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 48),

                    // ── Footer ────────────────────────────────────────────────
                    Container(height: 0.5, color: AppColors.border),
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 16,
                      runSpacing: 12,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('© 2026 Between Us', style: AppTypography.monoMeta.copyWith(fontSize: 11)),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                'by Rithik',
                                style: AppTypography.caption.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: () => _showPolicyModal(context, 'Privacy Policy', _privacyPolicyText),
                              child: Text('Privacy Policy', style: AppTypography.monoMeta.copyWith(fontSize: 10, color: AppColors.accentSecondary)),
                            ),
                            const SizedBox(width: 16),
                            GestureDetector(
                              onTap: () => _showPolicyModal(context, 'Terms of Service', _termsText),
                              child: Text('Terms', style: AppTypography.monoMeta.copyWith(fontSize: 10, color: AppColors.accentSecondary)),
                            ),
                            const SizedBox(width: 16),
                            GestureDetector(
                              onTap: () => _showPolicyModal(context, 'Contact & Sanctuary Support', _contactText),
                              child: Text('Contact', style: AppTypography.monoMeta.copyWith(fontSize: 10, color: AppColors.accentSecondary)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureBlock({
    required IconData icon,
    required String tag,
    required String title,
    required String description,
    required List<String> bulletPoints,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(child: Icon(icon, size: 18, color: AppColors.accent)),
              ),
              const SizedBox(width: 12),
              Text(
                tag,
                style: AppTypography.monoMeta.copyWith(
                  fontSize: 10,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accentSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(title, style: AppTypography.titleLarge.copyWith(fontSize: 20)),
          const SizedBox(height: 8),
          Text(description, style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary, height: 1.5)),
          const SizedBox(height: 16),
          ...bulletPoints.map(
            (bp) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(LucideIcons.check, size: 14, color: AppColors.accent),
                  const SizedBox(width: 8),
                  Expanded(child: Text(bp, style: AppTypography.bodySmall.copyWith(color: AppColors.textPrimary))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepCard(String number, String title, String description) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(number, style: AppTypography.monoMeta.copyWith(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.accent)),
          const SizedBox(height: 8),
          Text(title, style: AppTypography.titleSmall.copyWith(fontSize: 14)),
          const SizedBox(height: 6),
          Text(description, style: AppTypography.bodySmall.copyWith(fontSize: 12, color: AppColors.textSecondary, height: 1.4)),
        ],
      ),
    );
  }

  void _showPolicyModal(BuildContext context, String title, String body) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (_, controller) => Padding(
          padding: const EdgeInsets.all(24),
          child: ListView(
            controller: controller,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: AppTypography.titleLarge),
                  IconButton(icon: const Icon(LucideIcons.x, size: 20), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 16),
              Text(body, style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary, height: 1.6)),
            ],
          ),
        ),
      ),
    );
  }

  static const String _privacyPolicyText =
      'Between Us Privacy Policy:\n\n'
      '1. Your data is yours: All diary entries are private by default and protected by database Row-Level Security.\n'
      '2. Zero Advertising: We never monetize your personal diary, thoughts, or relationships.\n'
      '3. Selective Sharing: When you share a thought or memory, only the friends explicitly approved by you can read it.\n'
      '4. Erasure: When you delete an entry or delete your account, your records and attachments are completely removed from the sanctuary archive.';

  static const String _termsText =
      'Between Us Terms of Service:\n\n'
      'Between Us is designed as an intimate, respectful sanctuary for personal writing and memory preservation. '
      'Harassment, abusive behavior, and non-consensual content are strictly prohibited and will result in immediate termination of the companion circle.';

  static const String _contactText =
      'Sanctuary Support & Inquiries:\n\n'
      'Email: support@between.app\n'
      'GitHub: https://github.com/between-sanctuary/between\n'
      'Built with care for peaceful digital journaling.';
}
