import 'package:flutter/material.dart';
import 'package:notice_101/core/theme/app_colors.dart';
import 'package:notice_101/features/notices/presentation/widgets/demo_controls_sheet.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_filter_chips.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_list.dart';
import 'package:notice_101/features/notices/presentation/widgets/notices_app_bar.dart';

/// Main Notices screen - single screen notice board with floating demo controls.
class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NoticesAppBar(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: const Column(
              children: [
                NoticeFilterChips(),
                SizedBox(height: 8),
                Expanded(child: NoticeList()),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => const DemoControlsSheet(),
          );
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        child: const Icon(Icons.tune_rounded),
      ),
    );
  }
}
