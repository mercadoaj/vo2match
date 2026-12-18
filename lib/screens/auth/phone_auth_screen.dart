import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/env.dart';
import '../../config/theme.dart';
import '../../state/app_state.dart';

class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phone = TextEditingController(text: '+63');
  bool _sending = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final raw = _phone.text.trim().replaceAll(' ', '');
    if (!raw.startsWith('+') || raw.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter phone in E.164 format, e.g. +63917…')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.appState.sendOtp(raw);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpVerifyScreen(appState: widget.appState),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          children: [
            Image.asset(
              'assets/branding/vo2match-logo.webp',
              height: 88,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 16),
            Text(
              'vo2match',
              textAlign: TextAlign.center,
              style: GoogleFonts.bebasNeue(
                fontSize: 40,
                letterSpacing: 1.6,
                color: Vo2Colors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Athletes only. Sign in with your phone.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Vo2Colors.inkSoft,
                  ),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Phone number',
                hintText: '+63917…',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _sending ? null : _continue,
              child: Text(_sending ? 'Sending…' : 'Send code'),
            ),
            if (AppEnv.demoMode) ...[
              const SizedBox(height: 16),
              Text(
                'Demo mode: any phone + any 4+ digit code works. '
                'Set SUPABASE_URL / SUPABASE_ANON_KEY for real OTP.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Vo2Colors.inkSoft,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class OtpVerifyScreen extends StatefulWidget {
  const OtpVerifyScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen> {
  final _code = TextEditingController();
  bool _verifying = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() => _verifying = true);
    try {
      await widget.appState.verifyOtp(_code.text.trim());
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Enter the SMS code sent to ${widget.appState.pendingPhone ?? ''}',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: const InputDecoration(
                labelText: '6-digit code',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _verifying ? null : _verify,
              child: Text(_verifying ? 'Checking…' : 'Continue'),
            ),
          ],
        ),
      ),
    );
  }
}
