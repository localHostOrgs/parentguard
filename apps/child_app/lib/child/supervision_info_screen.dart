import 'package:flutter/material.dart';

import 'package:shared_ui/theme/app_theme.dart';

import 'package:shared_ui/widgets/common.dart';

/// Child-friendly explanation of what the parent can and cannot see.
class SupervisionInfoScreen extends StatelessWidget {
  const SupervisionInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('What can my parent see?')),
      body: const PageBody(
        children: [
          SectionLabel('Your parent CAN see'),
          AppCard(
            child: Column(
              children: [
                IconLine(
                  icon: Icons.check_circle_outline,
                  text:
                      'How long you use each type of app. Totals only, not '
                      'what you did inside them.',
                ),
                IconLine(
                  icon: Icons.check_circle_outline,
                  text:
                      'The limits and bedtime they set. You can see them too.',
                ),
                IconLine(
                  icon: Icons.check_circle_outline,
                  text: 'Whether your phone is connected to ParentGuard.',
                ),
                IconLine(
                  icon: Icons.check_circle_outline,
                  text: 'Your location, but only if you turn sharing on.',
                ),
              ],
            ),
          ),
          SectionLabel('Your parent CANNOT see'),
          AppCard(
            child: Column(
              children: [
                IconLine(
                  icon: Icons.block,
                  color: AppColors.danger,
                  text: 'Your messages or chats.',
                ),
                IconLine(
                  icon: Icons.block,
                  color: AppColors.danger,
                  text: 'Your photos, passwords or calls.',
                ),
                IconLine(
                  icon: Icons.block,
                  color: AppColors.danger,
                  text: 'Through your camera or microphone.',
                ),
                IconLine(
                  icon: Icons.block,
                  color: AppColors.danger,
                  text:
                      'Your screen, unless you say yes to a request. A red '
                      'indicator shows the whole time and you can stop it.',
                ),
              ],
            ),
          ),
          SizedBox(height: 16),
          AppCard(
            color: AppColors.blueTint,
            borderColor: AppColors.blueTint,
            child: Text(
              'Questions or worried about something? Talk to your parent. '
              'This app never hides from you.',
              style: TextStyle(height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
