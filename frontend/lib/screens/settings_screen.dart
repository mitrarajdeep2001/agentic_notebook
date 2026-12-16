import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _byoUrlCtrl = TextEditingController();
  final _byoKeyCtrl = TextEditingController();
  final _geminiCtrl = TextEditingController();
  final _openaiCtrl = TextEditingController();
  final _browserbaseCtrl = TextEditingController();
  final _fishCtrl = TextEditingController();

  bool _byoEnabled = false;
  String _plan = 'free';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final u = context.read<AppState>().user;
    if (u != null) {
      _nameCtrl.text = u.fullName;
      _byoUrlCtrl.text = u.byoServerUrl;
      _byoEnabled = u.byoBackendEnabled;
      _plan = u.plan;
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final patch = <String, dynamic>{
        'full_name': _nameCtrl.text.trim(),
        'plan': _plan,
        'byo_backend_enabled': _byoEnabled,
        'byo_server_url': _byoUrlCtrl.text.trim(),
      };
      if (_byoKeyCtrl.text.isNotEmpty) patch['byo_api_key'] = _byoKeyCtrl.text.trim();
      if (_geminiCtrl.text.isNotEmpty) patch['gemini_api_key'] = _geminiCtrl.text.trim();
      if (_openaiCtrl.text.isNotEmpty) patch['openai_api_key'] = _openaiCtrl.text.trim();
      if (_browserbaseCtrl.text.isNotEmpty) patch['browserbase_api_key'] = _browserbaseCtrl.text.trim();
      if (_fishCtrl.text.isNotEmpty) patch['fish_audio_api_key'] = _fishCtrl.text.trim();

      await context.read<AppState>().updateSettings(patch);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Sign in to manage settings')));
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Settings, Billing & BYO Backend', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              _section(
                'Profile & Subscription Plan',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Full name'),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Usage: ${user.aiGenerationsUsed} / ${user.byoBackendEnabled ? "∞" : user.aiGenerationsLimit} AI generations',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      children: [
                        for (final p in [('free', 'Free (\$0)'), ('monthly', 'Monthly (\$5/mo)'), ('yearly', 'Yearly (\$39.99/yr)')])
                          ChoiceChip(
                            label: Text(p.$2),
                            selected: _plan == p.$1,
                            selectedColor: const Color(0xFFEDE9FE),
                            onSelected: (_) => setState(() => _plan = p.$1),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _section(
                'Bring Your Own Backend (CloudHike Connect)',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Enable CloudHike / BYO Server', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('Removes Free notebook & AI generation limits using your own backend.'),
                      value: _byoEnabled,
                      onChanged: (v) => setState(() => _byoEnabled = v),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _byoUrlCtrl,
                      decoration: const InputDecoration(
                        labelText: 'CloudHike / Custom Server URL',
                        hintText: 'https://my-cloudhike.example.com',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _byoKeyCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'CloudHike Server API Key (optional)'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _section(
                'AI & Cloud Integrations (Optional)',
                Column(
                  children: [
                    TextField(
                      controller: _geminiCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Gemini API Key ${user.hasGeminiKey ? "(Configured)" : ""}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _openaiCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'OpenAI API Key ${user.hasOpenAiKey ? "(Configured)" : ""}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _browserbaseCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Browserbase API Key ${user.hasBrowserbaseKey ? "(Configured)" : ""}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _fishCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Fish Audio API Key ${user.hasFishAudioKey ? "(Configured)" : ""}',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.ctaBlack,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(_saving ? 'Saving...' : 'Save all settings', style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
