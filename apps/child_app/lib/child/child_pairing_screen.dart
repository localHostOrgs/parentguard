import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/demo_state.dart';

import 'package:shared_ui/theme/app_theme.dart';

import 'package:shared_ui/widgets/common.dart';

import 'child_intro_screen.dart';

/// Child: welcome + enter the pairing code the parent created.
class ChildPairingScreen extends StatefulWidget {
  const ChildPairingScreen({super.key});

  @override
  State<ChildPairingScreen> createState() => _ChildPairingScreenState();
}

class _ChildPairingScreenState extends State<ChildPairingScreen> {
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _join() {
    final result = demo.tryPair(_code.text);
    switch (result) {
      case PairResult.ok:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const ChildIntroScreen()),
        );
      case PairResult.expired:
        setState(
          () =>
              _error = 'This code has expired. Ask your parent for a new one.',
        );
      case PairResult.wrong:
        setState(
          () => _error =
              "That code didn't work. Check the numbers and try again.",
        );
    }
  }

  void _fillDemoCode() {
    if (demo.codeValid) {
      setState(() {
        _code.text = demo.formattedCode;
        _error = null;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No valid code. In the parent app, open Home → Invite a '
            "child's device and create one.",
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(actions: const [SwitchAppButton()]),
      body: PageBody(
        children: [
          const SizedBox(height: 8),
          const Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.tealTint,
              child: Icon(
                Icons.family_restroom,
                size: 42,
                color: AppColors.tealDark,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Join your family',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ask your parent to open ParentGuard and show you a pairing code. '
            'Type it in below.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.35),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')),
              LengthLimitingTextInputFormatter(7),
            ],
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: 4,
            ),
            decoration: InputDecoration(
              labelText: 'Pairing code',
              hintText: '000 000',
              errorText: _error,
              errorMaxLines: 2,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 16),
          PrimaryButton(label: 'Join family', onPressed: _join),
          TextButton(
            onPressed: _fillDemoCode,
            child: const Text('Demo: fill in the current code'),
          ),
          const SizedBox(height: 12),
          const AppCard(
            color: AppColors.blueTint,
            borderColor: AppColors.blueTint,
            child: IconLine(
              icon: Icons.visibility_outlined,
              color: AppColors.blueDark,
              text:
                  'ParentGuard never hides. You will always be able to see '
                  'what your parent can see.',
            ),
          ),
        ],
      ),
    );
  }
}
