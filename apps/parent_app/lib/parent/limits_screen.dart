import 'package:flutter/material.dart';

import '../state/demo_state.dart';

import 'package:shared_ui/theme/app_theme.dart';

import 'package:shared_ui/widgets/common.dart';

/// Parent "Limits" tab: daily limit per app group + bedtime schedule.
/// Every rule the parent sets here is shown to the child too.
class LimitsScreen extends StatelessWidget {
  const LimitsScreen({super.key});

  void _sent(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text("Update sent to ${demo.childName}'s phone"),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _pickTime(
    BuildContext context, {
    required TimeOfDay initial,
    required void Function(TimeOfDay) onPicked,
  }) async {
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      onPicked(picked);
      if (context.mounted) _sent(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: demo,
      builder: (context, _) {
        return PageBody(
          children: [
            Text(
              "Limits are sent to ${demo.childName}'s phone. "
              '${demo.childName} can see every rule you set.',
              style: const TextStyle(color: AppColors.muted, height: 1.35),
            ),
            const SectionLabel('Daily app limits'),
            for (final limit in demo.limits) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(limit.icon, color: AppColors.blueDark),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            limit.category,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Text(
                          fmtMinutes(limit.dailyLimitMin),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.blueDark,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: limit.dailyLimitMin.toDouble(),
                      min: 15,
                      max: 240,
                      divisions: 15,
                      label: fmtMinutes(limit.dailyLimitMin),
                      onChanged: (v) => demo.setLimit(limit, v.round()),
                      onChangeEnd: (_) => _sent(context),
                    ),
                    Text(
                      'Used today: ${fmtMinutes(limit.usedMin)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            const SectionLabel('Bedtime schedule'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  SwitchListTile(
                    value: demo.bedtimeOn,
                    onChanged: (v) {
                      demo.setBedtimeOn(v);
                      _sent(context);
                    },
                    title: const Text(
                      'Bedtime on',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Apps pause during these hours (on supported devices).',
                    ),
                  ),
                  if (demo.bedtimeOn) ...[
                    const Divider(height: 1, color: AppColors.line),
                    ListTile(
                      leading: const Icon(Icons.bedtime_outlined),
                      title: const Text('Bedtime starts'),
                      trailing: Text(
                        fmtTime(demo.bedtimeStart),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      onTap: () => _pickTime(
                        context,
                        initial: demo.bedtimeStart,
                        onPicked: demo.setBedtimeStart,
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.wb_sunny_outlined),
                      title: const Text('Wake-up time'),
                      trailing: Text(
                        fmtTime(demo.wakeTime),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      onTap: () => _pickTime(
                        context,
                        initial: demo.wakeTime,
                        onPicked: demo.setWakeTime,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            const AppCard(
              color: AppColors.amberTint,
              borderColor: AppColors.amberTint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Good to know',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.amber,
                    ),
                  ),
                  SizedBox(height: 6),
                  IconLine(
                    icon: Icons.info_outline,
                    color: AppColors.amber,
                    text:
                        'Limits work on supported Android setups. Some phones '
                        'cannot enforce every rule, and we will say so.',
                  ),
                  IconLine(
                    icon: Icons.wifi_off,
                    color: AppColors.amber,
                    text:
                        'If the phone is offline or a permission is turned '
                        'off, limits may pause. You will see a warning here.',
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
