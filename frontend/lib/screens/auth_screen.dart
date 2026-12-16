import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  final bool isSignUp;

  const AuthScreen({super.key, required this.isSignUp});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  String? _error;

  bool get _has8Chars => _passCtrl.text.length >= 8;
  bool get _hasLetter => RegExp(r'[A-Za-z]').hasMatch(_passCtrl.text);
  bool get _hasNumber => RegExp(r'[0-9]').hasMatch(_passCtrl.text);
  int get _strengthScore =>
      (_has8Chars ? 1 : 0) +
      (_hasLetter ? 1 : 0) +
      (_hasNumber ? 1 : 0) +
      (_passCtrl.text.length >= 12 ? 1 : 0);

  Future<void> _submit() async {
    setState(() => _error = null);
    final app = context.read<AppState>();
    try {
      if (widget.isSignUp) {
        await app.register(_nameCtrl.text.trim(), _emailCtrl.text.trim(), _passCtrl.text);
      } else {
        await app.login(_emailCtrl.text.trim(), _passCtrl.text);
      }
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _demoAccess() async {
    setState(() => _error = null);
    final app = context.read<AppState>();
    try {
      await app.demoLogin();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.watch<AppState>().loading;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: BrandLogo(
                onTap: () => Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 410),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.isSignUp ? 'Create your account' : 'Welcome back',
                        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.7),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.isSignUp
                            ? 'Start building your AI-powered notebooks in seconds.'
                            : 'Sign in to pick up where you left off.',
                        style: const TextStyle(color: AppColors.muted, fontSize: 14.5),
                      ),
                      const SizedBox(height: 24),
                      OutlinedButton.icon(
                        onPressed: loading ? null : _demoAccess,
                        icon: const Icon(Icons.auto_awesome, color: AppColors.violet, size: 18),
                        label: Text(
                          widget.isSignUp
                              ? 'Continue with Demo Workspace (Google / Guest)'
                              : 'Continue with Demo Workspace',
                          style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Row(
                        children: [
                          Expanded(child: Divider()),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'OR CONTINUE WITH EMAIL',
                              style: TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600),
                            ),
                          ),
                          Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (widget.isSignUp) ...[
                        const Text('Full name', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            hintText: 'Ada Lovelace',
                            prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      const Text('Email', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          hintText: 'you@example.com',
                          prefixIcon: Icon(Icons.mail_outline_rounded, size: 19),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text('Password', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _passCtrl,
                        obscureText: _obscure,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          hintText: widget.isSignUp ? 'Create a strong password' : 'Enter your password',
                          prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                          ),
                        ),
                      ),
                      if (widget.isSignUp) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            for (int i = 0; i < 4; i++)
                              Expanded(
                                child: Container(
                                  height: 4,
                                  margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: i < _strengthScore
                                        ? (_strengthScore >= 3 ? AppColors.emerald : AppColors.amber)
                                        : AppColors.border,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            _rule('8+ characters', _has8Chars),
                            _rule('A letter', _hasLetter),
                            _rule('A number', _hasNumber),
                          ],
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Text(_error!, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 13)),
                        ),
                      ],
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: loading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.ctaBlack,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          loading
                              ? 'Please wait...'
                              : (widget.isSignUp ? 'Create account →' : 'Sign in →'),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Center(
                        child: TextButton(
                          onPressed: () {
                            Navigator.pushReplacementNamed(
                              context,
                              widget.isSignUp ? '/sign-in' : '/sign-up',
                            );
                          },
                          child: Text(
                            widget.isSignUp
                                ? 'Already have an account? Sign in'
                                : 'New to Agentic Notebook? Create an account',
                            style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rule(String label, bool ok) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          ok ? Icons.check_circle_rounded : Icons.circle_outlined,
          size: 14,
          color: ok ? AppColors.emerald : AppColors.muted,
        ),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12, color: ok ? AppColors.emerald : AppColors.muted)),
      ],
    );
  }
}
