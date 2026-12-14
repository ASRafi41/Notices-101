import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_101/core/theme/app_radius.dart';
import 'package:notice_101/core/theme/app_spacing.dart';
import 'package:notice_101/features/notices/presentation/providers/manual_providers.dart';
import 'package:notice_101/features/notices/presentation/providers/notice_notifier.dart';
import 'localized_text.dart';

/// Validates whether [url] is a usable HTTP or HTTPS link.
Uri? parseValidAttachmentUri(String? url) {
  if (url == null) return null;
  final trimmed = url.trim();
  if (trimmed.isEmpty) return null;

  final uri = Uri.tryParse(trimmed);
  if (uri == null) return null;
  if (!uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
    return null;
  }
  if (uri.host.isEmpty) return null;
  return uri;
}

/// Interactive chip displayed when a notice has a valid attachment link.
class NoticeAttachmentChip extends ConsumerWidget {
  const NoticeAttachmentChip({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final validUri = parseValidAttachmentUri(url);
    if (validUri == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final label = _attachmentDisplayLabel(context, validUri);

    return Semantics(
      button: true,
      label: '${context.openAttachment}: $label',
      child: ActionChip(
        avatar: Icon(
          Icons.attach_file,
          size: 16,
          color: theme.colorScheme.primary,
        ),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        tooltip: context.openAttachment,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.round),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
        ),
        onPressed: () async {
          final launcher = ref.read(attachmentLinkLauncherProvider);
          final opened = await launcher(validUri);
          if (!opened && context.mounted) {
            ref.read(noticeProvider.notifier).reportAttachmentOpenError();
          }
        },
      ),
    );
  }

  String _attachmentDisplayLabel(BuildContext context, Uri uri) {
    final lastSegment =
        uri.pathSegments.isNotEmpty ? uri.pathSegments.last : '';
    if (lastSegment.isNotEmpty) {
      return '${context.attachment}: $lastSegment';
    }
    return context.attachment;
  }
}
