import 'package:flutter/material.dart';
import 'package:notice_101/features/notices/presentation/widgets/notices_app_bar.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_filter_chips.dart';
import 'package:notice_101/features/notices/presentation/widgets/notice_list.dart';

/// Main Notices screen - single screen notice board.
class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NoticesAppBar(),
      body: Column(
        children: [
          const NoticeFilterChips(),
          const SizedBox(height: 8),
          const Expanded(child: NoticeList()),
        ],
      ),
    );
  }
}