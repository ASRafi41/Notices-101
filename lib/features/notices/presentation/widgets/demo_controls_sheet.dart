import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/core/localization/locale_controller.dart';
import 'package:notice_101/core/theme/app_colors.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/core/theme/theme_controller.dart';
import 'package:notice_101/features/notices/presentation/providers/manual_providers.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_state.dart';

/// Modal bottom sheet displaying demo controls (language, dark mode, loading, error, fail save, reset).
class DemoControlsSheet extends ConsumerStatefulWidget {
  const DemoControlsSheet({super.key});

  @override
  ConsumerState<DemoControlsSheet> createState() => _DemoControlsSheetState();
}

class _DemoControlsSheetState extends ConsumerState<DemoControlsSheet> {
  late bool _failNextSave;

  @override
  void initState() {
    super.initState();
    final mockApi = ref.read(mockNoticeApiProvider);
    _failNextSave =
        mockApi.failNextIndividualSave || mockApi.failNextReadAllSave;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mockApi = ref.watch(mockNoticeApiProvider);
    final notifier = ref.read(noticeProvider.notifier);
    final currentThemeMode = ref.watch(themeModeControllerProvider);
    final isDark =
        currentThemeMode == ThemeMode.dark ||
        (currentThemeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    final currentLocale = context.locale;
    final isBangla = currentLocale.languageCode == 'bn';

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Language Segmented Toggle
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: theme.colorScheme.outline.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          if (isBangla) {
                            await context.setLocale(const Locale('en'));
                            ref
                                .read(localeControllerProvider.notifier)
                                .toggle();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: !isBangla
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (!isBangla)
                                const Padding(
                                  padding: EdgeInsets.only(right: 6),
                                  child: Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              Text(
                                'English',
                                style: TextStyle(
                                  color: !isBangla
                                      ? Colors.white
                                      : theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          if (!isBangla) {
                            await context.setLocale(const Locale('bn'));
                            ref
                                .read(localeControllerProvider.notifier)
                                .toggle();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isBangla
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isBangla)
                                const Padding(
                                  padding: EdgeInsets.only(right: 6),
                                  child: Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              Text(
                                'বাংলা',
                                style: TextStyle(
                                  color: isBangla
                                      ? Colors.white
                                      : theme.colorScheme.onSurface,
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
              ),
              const SizedBox(height: AppSpacing.lg),

              // Dark Mode Toggle
              Row(
                children: [
                  const Icon(Icons.dark_mode_outlined, size: 22),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    'Dark mode',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const Spacer(),
                  Switch(
                    value: isDark,
                    onChanged: (val) {
                      ref.read(themeModeControllerProvider.notifier).toggle();
                    },
                    activeThumbColor: AppColors.primary,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Divider(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Show loading skeleton
              _DemoTile(
                icon: Icons.hourglass_empty_rounded,
                title: 'Show loading skeleton',
                subtitle: 'Reloads with the 5-second mock delay',
                onTap: () {
                  Navigator.of(context).pop();
                  mockApi.useDemoDelay = true;
                  notifier.refresh();
                },
              ),

              // Show empty state
              _DemoTile(
                icon: Icons.crop_square_outlined,
                title: 'Show empty state',
                subtitle: 'Server returns no notices',
                onTap: () {
                  Navigator.of(context).pop();
                  mockApi.emptyNextLoad = true;
                  notifier.loadNotices(filter: NoticeFilter.all);
                },
              ),

              // Show fetch error
              _DemoTile(
                icon: Icons.wifi_off_rounded,
                title: 'Show fetch error',
                subtitle: 'Next load fails once. Tap Retry to succeed',
                onTap: () {
                  Navigator.of(context).pop();
                  mockApi.failNextLoad = true;
                  notifier.refresh();
                },
              ),

              // Fail the next save Switch
              Row(
                children: [
                  const Icon(Icons.save_outlined, size: 22),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fail the next save',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Then open a notice or tap Mark all read. Snackbar Retry succeeds',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _failNextSave,
                    onChanged: (val) {
                      setState(() {
                        _failNextSave = val;
                        mockApi.failNextIndividualSave = val;
                        mockApi.failNextReadAllSave = val;
                      });
                    },
                    activeThumbColor: AppColors.primary,
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.sm),
              Divider(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppSpacing.sm),

              // Reset demo
              _DemoTile(
                icon: Icons.restart_alt_rounded,
                title: 'Reset demo',
                subtitle: 'Restore sample data and clear every switch',
                onTap: () async {
                  final navigator = Navigator.of(context);
                  await context.setLocale(const Locale('en'));
                  ref.read(localeControllerProvider.notifier).setEnglish();
                  ref.read(themeModeControllerProvider.notifier).setSystem();
                  if (navigator.canPop()) {
                    navigator.pop();
                  }
                  await notifier.resetDemo();
                },
              ),

              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DemoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 22, color: theme.colorScheme.onSurface),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
