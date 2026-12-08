import 'package:flutter/material.dart';

import '../state/demo_state.dart';

import 'package:shared_ui/theme/app_theme.dart';

import 'package:shared_ui/widgets/common.dart';

import 'supervision_info_screen.dart';

import 'package:shared_ui/models/app_limit.dart';

/// Child companion home: clear supervision status, today's limits, family
/// rules, location choice and the screen-share approval.
class ChildHomeScreen extends StatelessWidget {
  const ChildHomeScreen({super.key});

  Future<void> _approve(BuildContext context) async {
    // In the real app, Android's own MediaProjection permission prompt
    // appears here. This dialog simulates that step of the flow.
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start sharing your screen?'),
        content: const Text(
          'Android will show its own permission prompt like this one. '
          'A red indicator stays on the whole time and you can stop at '
          'any moment.\n\n(Simulated in this prototype.)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Start now'),
          ),
        ],
      ),
    );
    if (ok == true) demo.approveShare();
  }

  void _contactParent(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Message your parent',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            for (final msg in const [
              'I need more time',
              'I need help',
              'Please call me',
            ])
              ListTile(
                leading: const Icon(Icons.chat_bubble_outline),
                title: Text(msg),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Sent: "$msg" (demo)')),
                  );
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ParentGuard'),
        automaticallyImplyLeading: false,
        actions: const [SwitchAppButton()],
      ),
      body: ListenableBuilder(
        listenable: demo,
        builder: (context, _) {
          final status = demo.shareStatus;

          return PageBody(
            children: [
              // Needs attention first: a request, or a live session.
              if (status == ShareStatus.active)
                LiveShareBanner(
                  message: 'Your screen is being shared with your parent',
                  actionLabel: 'Stop sharing',
                  onAction: () => demo.stopShare(byChild: true),
                ),
              if (status == ShareStatus.waiting) ...[
                AppCard(
                  borderColor: AppColors.blue,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SCREEN SHARING',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: AppColors.blueDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Your parent requested a session',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'You can approve or decline. Nothing is shared '
                        'unless you approve.',
                        style: TextStyle(color: AppColors.muted, height: 1.35),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: SecondaryButton(
                              label: 'Decline',
                              onPressed: demo.declineShare,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: PrimaryButton(
                              label: 'Approve',
                              onPressed: () => _approve(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Supervision status (always visible)
              const AppCard(
                color: AppColors.tealTint,
                borderColor: AppColors.teal,
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_user,
                      size: 36,
                      color: AppColors.tealDark,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SUPERVISION IS ACTIVE',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: AppColors.tealDark,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Your family safety settings are visible here.',
                            style: TextStyle(height: 1.3),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Today's limits
              const SectionLabel("Today's limits"),
              AppCard(
                child: Column(
                  children: [
                    for (var i = 0; i < demo.limits.length; i++) ...[
                      if (i > 0) const SizedBox(height: 16),
                      _LimitRow(limit: demo.limits[i]),
                    ],
                  ],
                ),
              ),

              // Bedtime
              const SectionLabel('Family rules'),
              AppCard(
                child: Row(
                  children: [
                    const Icon(
                      Icons.bedtime_outlined,
                      color: AppColors.blueDark,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        demo.bedtimeOn
                            ? 'Rest time: ${fmtTime(demo.bedtimeStart)} – '
                                  '${fmtTime(demo.wakeTime)}'
                            : 'No bedtime schedule right now',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Location (the child's choice)
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: SwitchListTile(
                  value: demo.locationShared,
                  onChanged: (value) {
                    demo.setLocationShared(value);

                    if (value) {
                      demo.startLocationTracking();
                    }
                  },
                  title: const Text(
                    'Share my location with my parent',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: const Text(
                    'Optional. You can turn this off any time.',
                  ),
                ),
              ),

              // Screen sharing info when nothing is happening
              if (status == ShareStatus.idle ||
                  status == ShareStatus.declined ||
                  status == ShareStatus.ended) ...[
                const SizedBox(height: 12),
                const AppCard(
                  child: Row(
                    children: [
                      Icon(
                        Icons.screen_share_outlined,
                        color: AppColors.blueDark,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Screen sharing: no active session',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Your parent can ask to see your screen. You '
                              "will always be asked first.",
                              style: TextStyle(
                                color: AppColors.muted,
                                height: 1.3,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),
              SecondaryButton(
                icon: Icons.help_outline,
                label: 'What can my parent see?',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SupervisionInfoScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                icon: Icons.chat_bubble_outline,
                label: 'Contact my parent',
                onPressed: () => _contactParent(context),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LimitRow extends StatelessWidget {
  const _LimitRow({required this.limit});

  final AppLimit limit;

  @override
  Widget build(BuildContext context) {
    final String? note = limit.reached
        ? 'Limit reached for today'
        : limit.nearly
        ? 'Almost at your limit'
        : null;
    final Color noteColor = limit.reached ? AppColors.danger : AppColors.amber;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(limit.icon, size: 20, color: AppColors.blueDark),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                limit.category,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${limit.usedMin} min of ${limit.dailyLimitMin} min used',
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
        const SizedBox(height: 8),
        UsageBar(limit: limit),
        if (note != null) ...[
          const SizedBox(height: 6),
          Text(
            note,
            style: TextStyle(
              color: noteColor,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ],
    );
  }
}
