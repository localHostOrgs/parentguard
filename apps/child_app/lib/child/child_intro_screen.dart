import 'package:flutter/material.dart';

import '../state/demo_state.dart';

import 'package:shared_ui/theme/app_theme.dart';

import 'package:shared_ui/widgets/common.dart';

import 'child_home_screen.dart';

/// Child: "what does supervision mean?" + permissions overview.
/// The switches are placeholders. The real Android permission prompts
/// (usage access, location, notifications) come from the Kotlin side.
class ChildIntroScreen extends StatefulWidget {
  const ChildIntroScreen({super.key});

  @override
  State<ChildIntroScreen> createState() => _ChildIntroScreenState();
}

class _ChildIntroScreenState extends State<ChildIntroScreen> {
  bool _usage = true;
  bool _notifications = true;
  bool _location = demo.locationShared;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('How this works'),
        automaticallyImplyLeading: false,
        actions: const [SwitchAppButton()],
      ),
      body: PageBody(
        children: [
          const Text(
            "You're connected to your family. Here is what that means:",
            style: TextStyle(fontSize: 16, height: 1.35),
          ),
          const SizedBox(height: 12),
          const AppCard(
            child: Column(
              children: [
                IconLine(
                  icon: Icons.verified_user_outlined,
                  text:
                      'This app always shows "Supervision is active" so you '
                      'know it is on.',
                ),
                IconLine(
                  icon: Icons.rule,
                  text:
                      'Your parent can set limits and bedtime. You can see '
                      'every rule.',
                ),
                IconLine(
                  icon: Icons.screen_share_outlined,
                  text:
                      'Your parent can ask to see your screen, but only '
                      'if you say yes. A red indicator shows while it is on.',
                ),
              ],
            ),
          ),
          const SectionLabel('Permissions'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  value: _usage,
                  onChanged: (v) => setState(() => _usage = v),
                  title: const Text('Usage access'),
                  subtitle: const Text(
                    'Needed to show how long you use each type of app.',
                  ),
                ),
                const Divider(height: 1, color: AppColors.line),
                SwitchListTile(
                  value: _location,
                  onChanged: (v) {
                    setState(() => _location = v);
                    demo.setLocationShared(v);
                  },
                  title: const Text('Share my location (optional)'),
                  subtitle: const Text('You can turn this off any time.'),
                ),
                const Divider(height: 1, color: AppColors.line),
                SwitchListTile(
                  value: _notifications,
                  onChanged: (v) => setState(() => _notifications = v),
                  title: const Text('Notifications'),
                  subtitle: const Text('Reminders when you are near a limit.'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Prototype note: these are placeholders for the real Android '
              'permission screens.',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'I understand — continue',
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const ChildHomeScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
