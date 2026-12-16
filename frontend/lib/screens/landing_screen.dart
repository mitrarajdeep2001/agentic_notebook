import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/template_painter.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final _scrollCtrl = ScrollController();
  final _featuresKey = GlobalKey();
  final _templatesKey = GlobalKey();
  final _pricingKey = GlobalKey();
  final _faqKey = GlobalKey();

  String _selectedCategory = 'All';
  int? _openFaqIndex = 0;

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _enterDemo() async {
    final app = context.read<AppState>();
    try {
      await app.demoLogin();
      if (mounted) Navigator.pushReplacementNamed(context, '/dashboard');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backend connection error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollCtrl,
              child: Column(
                children: [
                  _buildHero(),
                  _buildHeroPreview(),
                  const SizedBox(height: 80),
                  Container(key: _featuresKey, child: _buildFeatures()),
                  const SizedBox(height: 80),
                  _buildHowItWorks(),
                  const SizedBox(height: 80),
                  Container(key: _templatesKey, child: _buildTemplatesShowcase()),
                  const SizedBox(height: 80),
                  Container(key: _pricingKey, child: _buildPricing()),
                  const SizedBox(height: 80),
                  Container(key: _faqKey, child: _buildFaq()),
                  const SizedBox(height: 72),
                  _buildBottomCta(),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final wide = MediaQuery.of(context).size.width > 860;
    return Container(
      height: 68,
      padding: EdgeInsets.symmetric(horizontal: wide ? 48 : 18),
      decoration: const BoxDecoration(
        color: Color(0xFAFFFFFF),
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Row(
            children: [
              BrandLogo(onTap: () => _scrollCtrl.animateTo(0, duration: const Duration(milliseconds: 400), curve: Curves.easeOut)),
              if (wide) ...[
                const Spacer(),
                _navLink('Features', () => _scrollTo(_featuresKey)),
                _navLink('Templates', () => _scrollTo(_templatesKey)),
                _navLink('Pricing', () => _scrollTo(_pricingKey)),
                _navLink('FAQ', () => _scrollTo(_faqKey)),
              ],
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/sign-in'),
                child: const Text(
                  'Sign in',
                  style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () => Navigator.pushNamed(context, '/sign-up'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.ctaBlack,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Get started free', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navLink(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w500, fontSize: 14.5),
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    final w = MediaQuery.of(context).size.width;
    final isWide = w > 720;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, isWide ? 68 : 42, 24, 36),
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.5),
          radius: 1.1,
          colors: [
            AppColors.violet.withValues(alpha: 0.08),
            AppColors.magenta.withValues(alpha: 0.03),
            Colors.white,
          ],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            children: [
              InkWell(
                onTap: () => _scrollTo(_featuresKey),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          gradient: AppColors.brandGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'New',
                          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Voice notes & scheduled AI tasks →',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.ink),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'The notebook that ',
                    style: TextStyle(
                      fontSize: isWide ? 54 : 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.6,
                      height: 1.1,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.violet, width: 3.5)),
                    ),
                    child: Text(
                      'takes notes',
                      style: AppTheme.handwritten(
                        size: isWide ? 60 : 40,
                        color: AppColors.violet,
                      ),
                    ),
                  ),
                  Text(
                    ' for you.',
                    style: TextStyle(
                      fontSize: isWide ? 54 : 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.6,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Agentic Notebook pairs a beautiful handwritten canvas with an AI agent that sketches study notes and diagrams, researches the web in a cloud browser, and keeps your pages up to date on a schedule.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, color: AppColors.muted, height: 1.55),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.pushNamed(context, '/sign-up'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.ctaBlack,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(
                      'Start writing — it’s free →',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _enterDemo,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text(
                      'Open Interactive Demo Workspace',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Free forever plan · No credit card needed · Runs on Flutter + Python UV',
                style: TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroPreview() {
    final wide = MediaQuery.of(context).size.width > 920;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: AppColors.violet.withValues(alpha: 0.08),
                  blurRadius: 36,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // Window Chrome
                Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      _dot(const Color(0xFFFF5F57)),
                      const SizedBox(width: 7),
                      _dot(const Color(0xFFFEBC2E)),
                      const SizedBox(width: 7),
                      _dot(const Color(0xFF28C840)),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Text(
                          '🔬 Biology · Photosynthesis · Page 3 of 8',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink),
                        ),
                      ),
                      const Icon(Icons.cloud_done_outlined, size: 16, color: AppColors.emerald),
                      const SizedBox(width: 6),
                      const Text('Saved', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.ctaBlack,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Share',
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                // Workspace Split
                wide
                    ? IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 7, child: _previewCanvas()),
                            Container(width: 1, color: AppColors.border),
                            Expanded(flex: 4, child: _previewAgentSidebar()),
                          ],
                        ),
                      )
                    : Column(
                        children: [
                          _previewCanvas(),
                          const Divider(height: 1),
                          _previewAgentSidebar(),
                        ],
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dot(Color c) => Container(
        width: 11,
        height: 11,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );

  Widget _previewCanvas() {
    return CustomPaint(
      painter: const TemplatePainter(templateId: 'dotted'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF08A),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'Photosynthesis',
                style: AppTheme.handwritten(size: 32, color: AppColors.ink),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'how plants turn sunlight into food',
              style: AppTheme.handwritten(size: 19, color: AppColors.muted, weight: FontWeight.w500),
            ),
            const SizedBox(height: 18),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _flowBox('☀️ Light energy', 'Sunlight + chlorophyll', const Color(0xFFFEF3C7), const Color(0xFFF59E0B)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward_rounded, color: AppColors.indigo),
                  ),
                  _flowBox('🌿 Chloroplast', 'CO₂ + H₂O reaction', const Color(0xFFD1FAE5), const Color(0xFF10B981)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward_rounded, color: AppColors.indigo),
                  ),
                  _flowBox('🍬 Glucose + O₂', 'Stored chemical energy', const Color(0xFFEDE9FE), const Color(0xFF8B5CF6)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Key points', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                      SizedBox(height: 6),
                      Text('• Light-dependent reactions occur in thylakoids', style: TextStyle(fontSize: 12.5, color: AppColors.ink)),
                      SizedBox(height: 3),
                      Text('• Calvin cycle fixes CO₂ into glucose', style: TextStyle(fontSize: 12.5, color: AppColors.ink)),
                      SizedBox(height: 3),
                      Text('• Releases oxygen as a vital byproduct', style: TextStyle(fontSize: 12.5, color: AppColors.ink)),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF08A),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(2, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      'Recap ✏️\n6CO₂ + 6H₂O + light\n→ C₆H₁₂O₆ + 6O₂',
                      style: AppTheme.handwritten(size: 16.5, color: const Color(0xFF78350F)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _flowBox(String title, String sub, Color bg, Color border) {
    return Container(
      width: 148,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
          const SizedBox(height: 3),
          Text(sub, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        ],
      ),
    );
  }

  Widget _previewAgentSidebar() {
    const steps = [
      'Read the page and template',
      'Planned a 3-part layout',
      'Drew the flow diagram',
      'Wrote key points',
      'Added a recap sticky',
    ];
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 16, color: AppColors.violet),
              const SizedBox(width: 6),
              const Text('Notebook agent', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Online',
                  style: TextStyle(color: Color(0xFF065F46), fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.ctaBlack,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Turn chapter 4 into an illustrated study page',
                style: TextStyle(color: Colors.white, fontSize: 12.5),
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final s in steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, size: 15, color: AppColors.violet),
                  const SizedBox(width: 7),
                  Expanded(child: Text(s, style: const TextStyle(fontSize: 12.5, color: AppColors.ink))),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Done! Every stroke, label and sticky is a real element — drag, recolor or ask me to revise.',
              style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Ask the agent…', style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
                ),
                const Icon(Icons.mic_none_rounded, size: 18, color: AppColors.muted),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    gradient: AppColors.brandGradient,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatures() {
    final cards = [
      (
        Icons.auto_fix_high_rounded,
        const Color(0xFFEDE9FE),
        AppColors.violet,
        'An agent that writes and draws on your page',
        'Ask for a sketchnote, summary, or study diagram. Every heading, arrow, sticky note, and stroke is a real editable element you can drag or recolor.',
        'Try: “Explain the water cycle as a sketchnote”'
      ),
      (
        Icons.travel_explore_rounded,
        const Color(0xFFE0F2FE),
        AppColors.cyan,
        'Research with a cloud browser',
        'Send the agent to search the live web, read top sources, and write cited takeaways plus link preview cards directly onto your page.',
        'Browserbase + Live HTTP Research'
      ),
      (
        Icons.schedule_rounded,
        const Color(0xFFD1FAE5),
        AppColors.emerald,
        'Scheduled AI tasks',
        'Set recurring daily or weekly prompts like Morning AI trends or Weekly review page with full execution logs.',
        'APScheduler Cron Engine'
      ),
      (
        Icons.graphic_eq_rounded,
        const Color(0xFFFCE7F3),
        AppColors.magenta,
        'Talk, and it takes notes',
        'Dictate voice memos and let the agent transcribe them into neat handwritten cursive or sticky notes.',
        'Fish Audio Ready · “...remind me to email the lab results”'
      ),
      (
        Icons.ios_share_rounded,
        const Color(0xFFFEF3C7),
        AppColors.amber,
        'Export & share',
        'Download crisp PDFs, high-res PNGs, or complete ZIP archives, or publish a live read-only /share link.',
        'PDF · PNG · ZIP · Public /share'
      ),
      (
        Icons.widgets_outlined,
        const Color(0xFFE0E7FF),
        AppColors.indigo,
        'Everything a page needs',
        'Ink & pen, Sticky notes, Shapes & arrows, Tables, Code blocks, Equations, Link previews, and Images on unlimited pages.',
        '8 Interactive Canvas Element Types'
      ),
      (
        Icons.dns_outlined,
        const Color(0xFFD1FAE5),
        AppColors.emerald,
        'Bring your own backend',
        'Connect your own CloudHike server or Python UV backend & AI API keys in Settings to lift all platform limits.',
        'CloudHike Connect · Connected'
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            children: [
              const Text(
                'Pen and paper, with a brilliant assistant',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.9),
              ),
              const SizedBox(height: 10),
              const Text(
                'Everything you need to capture ideas, research topics, and automate your notebooks.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.muted),
              ),
              const SizedBox(height: 36),
              Wrap(
                spacing: 18,
                runSpacing: 18,
                children: [
                  for (final c in cards)
                    SizedBox(
                      width: 356,
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: c.$2,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(c.$1, color: c.$3, size: 22),
                            ),
                            const SizedBox(height: 14),
                            Text(c.$4, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Text(c.$5, style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.5)),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceAlt,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              child: Text(
                                c.$6,
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.ink),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHowItWorks() {
    const steps = [
      ('1', 'Pick a page', 'Choose from 15 structured templates or start with a blank sheet.'),
      ('2', 'Write, draw or just ask', 'Sketch with the pen, type sticky notes, dictate voice, or prompt the AI agent.'),
      ('3', 'Share, export, automate', 'Publish a share link, export PDF/PNG/ZIP, or schedule recurring agent updates.'),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1060),
          child: Column(
            children: [
              const Text(
                'From blank page to finished notes in a minute',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.8),
              ),
              const SizedBox(height: 32),
              Wrap(
                spacing: 20,
                runSpacing: 20,
                alignment: WrapAlignment.center,
                children: [
                  for (final s in steps)
                    SizedBox(
                      width: 320,
                      child: Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                gradient: AppColors.brandGradient,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                s.$1,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(s.$2, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            Text(s.$3, style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.45)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTemplatesShowcase() {
    const categories = ['All', 'Basic', 'Planners', 'Creators', 'Learning', 'Developers'];
    final visible = _selectedCategory == 'All'
        ? kAllTemplates
        : kAllTemplates.where((t) => t.category == _selectedCategory).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            children: [
              const Text(
                'A page for every kind of thinking',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.9),
              ),
              const SizedBox(height: 10),
              const Text(
                '15 built-in templates across Basic, Planners, Creators, Learning, and Developers.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15.5, color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final cat in categories)
                    ChoiceChip(
                      label: Text(cat),
                      selected: _selectedCategory == cat,
                      selectedColor: AppColors.ctaBlack,
                      labelStyle: TextStyle(
                        color: _selectedCategory == cat ? Colors.white : AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                alignment: WrapAlignment.center,
                children: [
                  for (final t in visible)
                    SizedBox(
                      width: 206,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 118,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: CustomPaint(
                                painter: TemplatePainter(templateId: t.id, isThumbnail: true),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                            const SizedBox(height: 2),
                            Text(t.description, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPricing() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Column(
            children: [
              const Text(
                'Simple plans for every notebook',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.9),
              ),
              const SizedBox(height: 10),
              const Text(
                'Start free. Upgrade for unlimited notebooks and a monthly AI allowance, or bring your own CloudHike backend and skip the limits entirely.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15.5, color: AppColors.muted),
              ),
              const SizedBox(height: 34),
              Wrap(
                spacing: 20,
                runSpacing: 20,
                alignment: WrapAlignment.center,
                children: [
                  _pricingCard(
                    title: 'Free',
                    subtitle: 'Try notebooks and the AI agent.',
                    price: '\$0',
                    period: 'forever',
                    perks: const [
                      'Up to 2 notebooks',
                      '5 AI generations',
                      'All page templates',
                      'Share notebooks',
                      'Unlimited with your own CloudHike backend',
                    ],
                    cta: 'Start for free',
                    highlighted: false,
                  ),
                  _pricingCard(
                    title: 'Monthly',
                    subtitle: 'Everything you need, billed monthly.',
                    price: '\$5',
                    period: '/ month',
                    perks: const [
                      'Unlimited notebooks',
                      '20 AI-generated pages per month',
                      'Scheduled AI tasks',
                      'Cloud browser research',
                      'Cancel anytime',
                    ],
                    cta: 'Get Monthly',
                    highlighted: false,
                  ),
                  _pricingCard(
                    title: 'Yearly',
                    subtitle: 'The best value, billed once a year.',
                    price: '\$39.99',
                    period: '/ year',
                    badge: 'Best value · save 33%',
                    perks: const [
                      'Unlimited notebooks',
                      '30 AI-generated pages per month',
                      'Scheduled AI tasks',
                      'Cloud browser research',
                      'Priority support',
                    ],
                    cta: 'Get Yearly',
                    highlighted: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pricingCard({
    required String title,
    required String subtitle,
    required String price,
    required String period,
    required List<String> perks,
    required String cta,
    required bool highlighted,
    String? badge,
  }) {
    return SizedBox(
      width: 320,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: highlighted ? AppColors.violet : AppColors.border,
                width: highlighted ? 1.8 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 13.5, color: AppColors.muted)),
                const SizedBox(height: 20),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(price, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, letterSpacing: -1.2)),
                      const SizedBox(width: 6),
                      Text(period, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                for (final p in perks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_rounded, size: 17, color: AppColors.violet),
                        const SizedBox(width: 8),
                        Expanded(child: Text(p, style: const TextStyle(fontSize: 13.5))),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: highlighted
                      ? ElevatedButton(
                          onPressed: () => Navigator.pushNamed(context, '/sign-up'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.ctaBlack,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: Text(cta, style: const TextStyle(fontWeight: FontWeight.w600)),
                        )
                      : OutlinedButton(
                          onPressed: () => Navigator.pushNamed(context, '/sign-up'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.ink,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: Text(cta, style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                ),
              ],
            ),
          ),
          if (badge != null)
            Positioned(
              top: -12,
              left: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFaq() {
    const items = [
      (
        'What counts as an AI generation?',
        'Each request to the AI agent — inside a notebook or a scheduled task run — counts as one generation. Failed requests do not count.'
      ),
      (
        'When do AI generations reset?',
        'Paid plans reset on the 1st of every month (UTC). Free accounts include 5 generations total.'
      ),
      (
        'Can I cancel anytime?',
        'Yes. Switch or cancel anytime from Settings → Billing. Your notebooks and pages are never deleted.'
      ),
      (
        'How does CloudHike Connect remove limits?',
        'When you enable Bring Your Own Backend in Settings, notebooks and AI requests use your configured server and API keys with no platform limits.'
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              const Text(
                'Questions',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.8),
              ),
              const SizedBox(height: 24),
              for (int i = 0; i < items.length; i++)
                Container(
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 6),
                        title: Text(items[i].$1, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                        trailing: Icon(
                          _openFaqIndex == i ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                        ),
                        onTap: () => setState(() => _openFaqIndex = _openFaqIndex == i ? null : i),
                      ),
                      if (_openFaqIndex == i)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              items[i].$2,
                              style: const TextStyle(color: AppColors.muted, fontSize: 14, height: 1.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomCta() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 52),
            decoration: BoxDecoration(
              gradient: AppColors.darkBannerGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Your next notebook ',
                      style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'draws itself.',
                      style: AppTheme.handwritten(size: 40, color: const Color(0xFFF0ABFC)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Two notebooks and five AI generations are on us. No card, no catch.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 15.5),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.pushNamed(context, '/sign-up'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Start writing — it’s free →', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: Wrap(
            spacing: 20,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const BrandLogo(iconSize: 26, fontSize: 15),
              const Text(
                '© 2026 Agentic Notebook · Flutter + Python UV',
                style: TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
