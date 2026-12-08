import 'package:flutter/material.dart';

import '../state/demo_state.dart';

import 'package:shared_ui/theme/app_theme.dart';

import 'package:shared_ui/widgets/common.dart';

/// Parent "Settings" tab: account, consent history (audit trail), privacy
/// information and account deletion.
class ParentSettingsScreen extends StatelessWidget {
  const ParentSettingsScreen({super.key});

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account and data?'),
        content: const Text(
          'This would remove your family group and all linked data. '
          '(Demo only: nothing is deleted in this prototype.)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Demo: account deletion would be requested here.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: demo,
      builder: (context, _) {
        final log = demo.consentLog.take(8).toList();

        return PageBody(
          children: [
            const SectionLabel('Account'),
            AppCard(
              child: Row(
                children: [
                  const Icon(
                    Icons.account_circle_outlined,
                    size: 36,
                    color: AppColors.blueDark,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Parent account',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          demo.parentEmail,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SectionLabel('Consent history'),
            AppCard(
              child: log.isEmpty
                  ? const Text('Nothing yet.')
                  : Column(
                      children: [
                        for (final e in log)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 48,
                                  child: Text(
                                    fmtClock(e.time),
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Expanded(child: Text(e.text)),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
            const SectionLabel('Privacy'),
            const AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconLine(
                    icon: Icons.visibility_outlined,
                    text:
                        'Your child can always see that supervision is active '
                        'and which rules apply.',
                  ),
                  IconLine(
                    icon: Icons.videocam_off_outlined,
                    text: 'Screen shares are never recorded by default.',
                  ),
                  IconLine(
                    icon: Icons.compress,
                    text:
                        'Only the minimum necessary data is collected. We do '
                        'not read private messages.',
                  ),
                  IconLine(
                    icon: Icons.gavel_outlined,
                    text:
                        "Retention periods will follow Kenya's Data Protection "
                        'Act, 2019 and legal advice before release.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SecondaryButton(
              icon: Icons.delete_outline,
              label: 'Delete account and data',
              onPressed: () => _confirmDelete(context),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              icon: Icons.logout,
              label: 'Sign out',
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ],
        );
      },
    );
  }
}
