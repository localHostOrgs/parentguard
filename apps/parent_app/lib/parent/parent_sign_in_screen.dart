import 'package:flutter/material.dart';

import '../state/demo_state.dart';

import 'package:shared_ui/theme/app_theme.dart';

import 'package:shared_ui/widgets/common.dart';

import 'parent_shell.dart';

/// Parent sign in / create account. No real authentication yet - the
/// backend member will replace `_submit` with Firebase Authentication.
class ParentSignInScreen extends StatefulWidget {
  const ParentSignInScreen({super.key});

  @override
  State<ParentSignInScreen> createState() => _ParentSignInScreenState();
}

class _ParentSignInScreenState extends State<ParentSignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  // Pre-filled to make demos quick. Remove when real auth is connected.
  final _email = TextEditingController(text: 'parent@example.com');
  final _password = TextEditingController(text: 'password123');

  bool _create = false;
  bool _hidePassword = true;
  bool _agree = false;
  bool _agreeError = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final valid = _formKey.currentState!.validate();
    if (_create && !_agree) {
      setState(() => _agreeError = true);
      return;
    }
    if (!valid) return;

    demo.parentEmail = _email.text.trim();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const ParentShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: PageBody(
        children: [
          Text(
            _create ? 'Create your family account' : 'Welcome back',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            _create
                ? 'Set up supervision that is open and honest with your child.'
                : 'Sign in to see your family dashboard.',
            style: const TextStyle(color: AppColors.muted, height: 1.3),
          ),
          const SizedBox(height: 24),
          Form(
            key: _formKey,
            child: Column(
              children: [
                if (_create) ...[
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(
                      labelText: 'Your name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Please enter your name'
                        : null,
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                  validator: (v) {
                    final t = (v ?? '').trim();
                    if (!t.contains('@') || !t.contains('.')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _hidePassword,
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _hidePassword
                          ? 'Show password'
                          : 'Hide password',
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    ),
                  ),
                  validator: (v) =>
                      (v ?? '').length < 8 ? 'Use at least 8 characters' : null,
                ),
              ],
            ),
          ),
          if (_create) ...[
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _agree,
              onChanged: (v) => setState(() {
                _agree = v ?? false;
                if (_agree) _agreeError = false;
              }),
              title: const Text(
                "I'm the parent or legal guardian of the child I will "
                'supervise, and I will explain supervision to them.',
                style: TextStyle(fontSize: 14, height: 1.3),
              ),
            ),
            if (_agreeError)
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 4),
                child: Text(
                  'Please confirm this to continue.',
                  style: TextStyle(color: AppColors.danger, fontSize: 13),
                ),
              ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: _create ? 'Create account' : 'Sign in',
            onPressed: _submit,
          ),
          const SizedBox(height: 8),
          if (!_create)
            TextButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Demo: a password reset link would be sent.'),
                ),
              ),
              child: const Text('Forgot password?'),
            ),
          TextButton(
            onPressed: () => setState(() {
              _create = !_create;
              _agreeError = false;
            }),
            child: Text(
              _create
                  ? 'I already have an account'
                  : 'New here? Create an account',
            ),
          ),
        ],
      ),
    );
  }
}
