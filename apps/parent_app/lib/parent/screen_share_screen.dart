import 'package:flutter/material.dart';

import '../state/demo_state.dart';

import 'package:shared_ui/theme/app_theme.dart';

import 'package:shared_ui/widgets/common.dart';

/// Parent side of the consent-based screen-share flow:
/// request -> waiting -> (approved: live | declined) -> ended.
/// Nothing is ever shared until the child approves.
class ScreenShareScreen extends StatelessWidget {
  const ScreenShareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Screen sharing'),
        actions: const [SwitchAppButton()],
      ),
      body: ListenableBuilder(
        listenable: demo,
        builder: (context, _) => PageBody(children: _children(context)),
      ),
    );
  }

  List<Widget> _children(BuildContext context) {
    final child = demo.childName;

    switch (demo.shareStatus) {
      case ShareStatus.idle:
        return [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ask $child to share their screen',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                IconLine(
                  icon: Icons.check_circle_outline,
                  text: '$child gets your request and can approve or decline.',
                ),
                const IconLine(
                  icon: Icons.check_circle_outline,
                  text: 'A visible indicator stays on the whole time.',
                ),
                IconLine(
                  icon: Icons.check_circle_outline,
                  text: 'Nothing is recorded, and $child can stop at any time.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            icon: Icons.send_outlined,
            label: 'Send request',
            onPressed: demo.requestShare,
          ),
        ];

      case ShareStatus.waiting:
        return [
          AppCard(
            child: Column(
              children: [
                const SizedBox(height: 8),
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                const Text(
                  'SCREEN SHARE REQUEST',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Waiting for $child to approve',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Demo tip: tap the swap icon at the top to open the child '
                  'app, then approve or decline there.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, height: 1.35),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SecondaryButton(
            label: 'Cancel request',
            onPressed: demo.cancelRequest,
          ),
        ];

      case ShareStatus.active:
        return [
          LiveShareBanner(
            message: 'Live — $child can see that sharing is on',
            actionLabel: 'End',
            onAction: () => demo.stopShare(byChild: false),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: AspectRatio(
                aspectRatio: 9 / 16,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.phone_android,
                        color: Colors.white54,
                        size: 48,
                      ),
                      SizedBox(height: 12),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Live view placeholder.\nThe real stream will come '
                          'from Android MediaProjection.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            icon: Icons.stop_circle_outlined,
            label: 'End session',
            onPressed: () => demo.stopShare(byChild: false),
          ),
        ];

      case ShareStatus.declined:
        return [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$child said no this time',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "That's okay. Nothing was shared. You could talk about "
                  'what you were worried about together.',
                  style: TextStyle(color: AppColors.muted, height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Back to dashboard',
            onPressed: () {
              demo.resetShare();
              Navigator.of(context).pop();
            },
          ),
        ];

      case ShareStatus.ended:
        final d = demo.lastShareDuration ?? Duration.zero;
        return [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Session ended',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Lasted ${d.inMinutes} min ${d.inSeconds % 60} s. '
                  'No recording was saved.',
                  style: const TextStyle(color: AppColors.muted, height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Done',
            onPressed: () {
              demo.resetShare();
              Navigator.of(context).pop();
            },
          ),
        ];
    }
  }
}
