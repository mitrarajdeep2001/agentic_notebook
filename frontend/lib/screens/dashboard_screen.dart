import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/template_painter.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _search = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final app = context.read<AppState>();
      if (!app.isAuthenticated) {
        Navigator.pushReplacementNamed(context, '/sign-in');
      } else {
        app.refreshNotebooks();
        app.refreshUser();
      }
    });
  }

  Future<void> _showCreateNotebookDialog() async {
    final titleCtrl = TextEditingController();
    String selectedEmoji = '📓';
    String selectedCover = 'violet';
    String selectedTemplate = 'dotted';

    const emojis = ['📓', '🔬', '🌍', '💡', '💻', '📐', '📚', '🎨'];

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Create new notebook', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Notebook title', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: titleCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(hintText: 'e.g. Organic Chemistry Notes'),
                  ),
                  const SizedBox(height: 16),
                  const Text('Icon', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final e in emojis)
                        ChoiceChip(
                          label: Text(e, style: const TextStyle(fontSize: 18)),
                          selected: selectedEmoji == e,
                          onSelected: (_) => setModalState(() => selectedEmoji = e),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Cover style', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    children: [
                      for (final c in kCoverStyles)
                        GestureDetector(
                          onTap: () => setModalState(() => selectedCover = c.id),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: c.colors),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selectedCover == c.id ? AppColors.ctaBlack : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: selectedCover == c.id
                                ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                                : null,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Default page template', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 148,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: kAllTemplates.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, idx) {
                        final tpl = kAllTemplates[idx];
                        final active = selectedTemplate == tpl.id;
                        return GestureDetector(
                          onTap: () => setModalState(() => selectedTemplate = tpl.id),
                          child: Container(
                            width: 112,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: active ? const Color(0xFFF5F3FF) : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: active ? AppColors.violet : AppColors.border,
                                width: active ? 1.8 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: CustomPaint(
                                      size: Size.infinite,
                                      painter: TemplatePainter(templateId: tpl.id, isThumbnail: true),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  tpl.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.ctaBlack,
                foregroundColor: Colors.white,
              ),
              child: const Text('Create notebook'),
            ),
          ],
        ),
      ),
    );

    if (created == true && mounted) {
      final title = titleCtrl.text.trim().isEmpty ? 'Untitled Notebook' : titleCtrl.text.trim();
      try {
        final nb = await context.read<AppState>().createNotebook(
              title: title,
              emoji: selectedEmoji,
              coverStyle: selectedCover,
              defaultTemplate: selectedTemplate,
            );
        if (mounted) {
          Navigator.pushNamed(context, '/notebook', arguments: nb.id);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.user;
    final wide = MediaQuery.of(context).size.width > 820;

    final filtered = app.notebooks
        .where((n) => n.title.toLowerCase().contains(_search.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Row(
        children: [
          if (wide) _buildSidebar(user),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(wide, user),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(28),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1080),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Your Notebook Shelf',
                                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'Open any notebook to sketch, type, run the AI agent, or export.',
                                        style: TextStyle(color: AppColors.muted, fontSize: 14),
                                      ),
                                    ],
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: _showCreateNotebookDialog,
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('New notebook'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.ctaBlack,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            if (filtered.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(48),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  children: [
                                    const Icon(Icons.menu_book_rounded, size: 42, color: AppColors.violet),
                                    const SizedBox(height: 12),
                                    const Text('No notebooks yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Create your first AI notebook or explore the Biology demo.',
                                      style: TextStyle(color: AppColors.muted),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                      onPressed: _showCreateNotebookDialog,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.ctaBlack,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Create notebook'),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Wrap(
                                spacing: 20,
                                runSpacing: 20,
                                children: [
                                  for (final nb in filtered) _notebookCard(nb),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(UserModel? user) {
    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BrandLogo(onTap: () => Navigator.pushNamed(context, '/')),
          const SizedBox(height: 26),
          _sideNavItem(Icons.book_outlined, 'Notebooks', true, () {}),
          _sideNavItem(Icons.schedule_rounded, 'Scheduled AI tasks', false, () {
            Navigator.pushNamed(context, '/schedules');
          }),
          _sideNavItem(Icons.settings_outlined, 'Settings & Billing', false, () {
            Navigator.pushNamed(context, '/settings');
          }),
          const Spacer(),
          if (user != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        user.byoBackendEnabled ? 'CLOUDHIKE BYO' : user.plan.toUpperCase(),
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.violet),
                      ),
                      const Spacer(),
                      if (!user.byoBackendEnabled)
                        Text(
                          '${user.aiGenerationsUsed}/${user.aiGenerationsLimit} AI',
                          style: const TextStyle(fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(user.fullName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      await context.read<AppState>().logout();
                      if (mounted) Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
                    },
                    child: const Row(
                      children: [
                        Icon(Icons.logout_rounded, size: 15, color: AppColors.muted),
                        SizedBox(width: 6),
                        Text('Sign out', style: TextStyle(fontSize: 12.5, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _sideNavItem(IconData icon, String label, bool active, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        dense: true,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        tileColor: active ? const Color(0xFFF5F3FF) : null,
        leading: Icon(icon, size: 19, color: active ? AppColors.violet : AppColors.muted),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? AppColors.ink : AppColors.muted,
          ),
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildTopBar(bool wide, UserModel? user) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (!wide) BrandLogo(iconSize: 28, fontSize: 15),
          if (!wide) const SizedBox(width: 12),
          SizedBox(
            width: wide ? 340 : 180,
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'Search notebooks...',
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                fillColor: AppColors.surfaceAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
          const Spacer(),
          if (!wide) ...[
            IconButton(
              tooltip: 'Scheduled AI tasks',
              onPressed: () => Navigator.pushNamed(context, '/schedules'),
              icon: const Icon(Icons.schedule_rounded),
            ),
            IconButton(
              tooltip: 'Settings & Billing',
              onPressed: () => Navigator.pushNamed(context, '/settings'),
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ],
      ),
    );
  }

  Widget _notebookCard(NotebookModel nb) {
    final cover = getCoverStyle(nb.coverStyle);
    return SizedBox(
      width: 242,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.pushNamed(context, '/notebook', arguments: nb.id),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tactile Notebook Cover with Spine
              Container(
                height: 138,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: cover.colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      color: Colors.black.withValues(alpha: 0.16),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(nb.emoji, style: const TextStyle(fontSize: 28)),
                                if (nb.isPublic)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.24),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      'Shared',
                                      style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                              ],
                            ),
                            Text(
                              nb.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${nb.pageCount} page${nb.pageCount == 1 ? '' : 's'} · ${nb.defaultTemplate.replaceAll('_', ' ')}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ),
                    PopupMenuButton<String>(
                      iconSize: 18,
                      padding: EdgeInsets.zero,
                      onSelected: (val) async {
                        if (val == 'share' && nb.isPublic) {
                          Navigator.pushNamed(context, '/share', arguments: nb.shareSlug);
                        } else if (val == 'delete') {
                          await context.read<AppState>().deleteNotebook(nb.id);
                        }
                      },
                      itemBuilder: (_) => [
                        if (nb.isPublic)
                          const PopupMenuItem(value: 'share', child: Text('View public share')),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete notebook', style: TextStyle(color: Colors.red)),
                        ),
                      ],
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
}
