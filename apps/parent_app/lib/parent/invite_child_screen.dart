import 'package:flutter/material.dart';

import '../state/demo_state.dart';

import 'package:shared_ui/theme/app_theme.dart';

import 'package:shared_ui/widgets/common.dart';

/// Parent creates a short-lived, single-use pairing code for the child's phone.
/// (A QR code option is planned; the code is the MVP.)
class InviteChildScreen extends StatelessWidget {
  const InviteChildScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invite a device'),
        actions: const [SwitchAppButton()],
      ),
      body: ListenableBuilder(
        listenable: demo,
        builder: (context, _) {
          final expires = demo.pairingExpiresAt;
          final digits = (demo.pairingCode ?? '').split('').join(' ');

          return PageBody(
            children: [
              const AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How pairing works',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 8),
                    IconLine(
                      icon: Icons.looks_one_outlined,
                      text: "Install ParentGuard on your child's phone.",
                    ),
                    IconLine(
                      icon: Icons.looks_two_outlined,
                      text: 'Open it and type in the code shown below.',
                    ),
                    IconLine(
                      icon: Icons.looks_3_outlined,
                      text:
                          'Your child reads what supervision means and chooses '
                          'which permissions to allow.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (demo.codeValid && expires != null)
                AppCard(
                  child: Column(
                    children: [
                      const SectionLabel('Pairing code'),
                      Semantics(
                        label: 'Pairing code: $digits',
                        child: ExcludeSemantics(
                          child: Text(
                            demo.formattedCode,
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 4,
                              color: AppColors.blueDark,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Valid until ${fmtClock(expires)} · works once',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ],
                  ),
                )
              else
                const AppCard(
                  child: Text(
                    'There is no active code. Codes expire after 10 minutes '
                    'and can only be used once, so create a fresh one when '
                    "you're ready.",
                    style: TextStyle(height: 1.35),
                  ),
                ),
              const SizedBox(height: 16),
              PrimaryButton(
                icon: Icons.refresh,
                label: demo.codeValid
                    ? 'Create a new code'
                    : 'Create pairing code',
                onPressed: demo.createPairingCode,
              ),
            ],
          );
        },
      ),
    );
  }
}
