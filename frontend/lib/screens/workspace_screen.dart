import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/download_helper.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/canvas_widget.dart';

class WorkspaceScreen extends StatefulWidget {
  final String notebookId;

  const WorkspaceScreen({super.key, required this.notebookId});

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> with SingleTickerProviderStateMixin {
  NotebookModel? _notebook;
  int _pageIndex = 0;
  bool _loading = true;
  bool _saving = false;
  bool _showAgentPanel = true;

  CanvasTool _tool = CanvasTool.select;
  Color _activeColor = const Color(0xFF111827);
  final double _strokeWidth = 2.8;
  String? _selectedElementId;
  double _zoom = 1.0;

  final List<List<CanvasElementModel>> _undoStack = [];
  final List<List<CanvasElementModel>> _redoStack = [];
  Timer? _autosaveTimer;

  // Agent sidebar state
  int _agentTab = 0; // 0: Chat, 1: Browser, 2: Voice, 3: Schedule
  List<AgentMessageModel> _messages = [];
  bool _agentRunning = false;
  Offset? _aiCursorPos;
  final _promptCtrl = TextEditingController();
  final _voiceCtrl = TextEditingController();
  String _voiceStyle = 'handwritten';
  final _schedNameCtrl = TextEditingController();
  final _schedPromptCtrl = TextEditingController();
  String _schedPreset = 'Every day · 8:00';
  String _schedCron = '0 8 * * *';

  late final AnimationController _waveCtrl;

  static const _palette = [
    Color(0xFF111827),
    Color(0xFF6366F1),
    Color(0xFF8B5CF6),
    Color(0xFFD946EF),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFF0284C7),
    Color(0xFFE11D48),
  ];

  PageModel? get _currentPage =>
      (_notebook != null && _notebook!.pages.isNotEmpty)
          ? _notebook!.pages[_pageIndex.clamp(0, _notebook!.pages.length - 1)]
          : null;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat();
    _load();
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _waveCtrl.dispose();
    _promptCtrl.dispose();
    _voiceCtrl.dispose();
    _schedNameCtrl.dispose();
    _schedPromptCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = context.read<AppState>().api;
    try {
      final nb = await api.getNotebook(widget.notebookId);
      final msgs = await api.getAgentMessages(widget.notebookId);
      if (mounted) {
        setState(() {
          _notebook = nb;
          _messages = msgs;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load notebook: $e')));
      }
    }
  }

  void _updatePageElements(List<CanvasElementModel> newElements, {bool recordUndo = true}) {
    final page = _currentPage;
    if (page == null) return;
    if (recordUndo) {
      _undoStack.add(page.elements.map((e) => e.copy()).toList());
      _redoStack.clear();
    }
    setState(() {
      page.elements = newElements;
      _saving = true;
    });
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 350), _saveCurrentPage);
  }

  Future<void> _saveCurrentPage() async {
    final nb = _notebook;
    final page = _currentPage;
    if (nb == null || page == null) return;
    try {
      await context.read<AppState>().api.updatePage(
            nb.id,
            page.id,
            title: page.title,
            template: page.template,
            elements: page.elements,
          );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _undo() {
    final page = _currentPage;
    if (page == null || _undoStack.isEmpty) return;
    _redoStack.add(page.elements.map((e) => e.copy()).toList());
    final prev = _undoStack.removeLast();
    _updatePageElements(prev, recordUndo: false);
  }

  void _redo() {
    final page = _currentPage;
    if (page == null || _redoStack.isEmpty) return;
    _undoStack.add(page.elements.map((e) => e.copy()).toList());
    final next = _redoStack.removeLast();
    _updatePageElements(next, recordUndo: false);
  }

  Future<void> _animateAiCursor(List<CanvasElementModel> added) async {
    for (final el in added) {
      if (!mounted) return;
      setState(() => _aiCursorPos = Offset(el.x + 18, el.y + 18));
      await Future.delayed(const Duration(milliseconds: 360));
    }
    if (mounted) {
      await Future.delayed(const Duration(milliseconds: 500));
      setState(() => _aiCursorPos = null);
    }
  }

  Future<void> _runAgentPrompt(String prompt, {String mode = 'chat'}) async {
    final nb = _notebook;
    final page = _currentPage;
    if (nb == null || page == null || prompt.trim().isEmpty || _agentRunning) return;

    setState(() => _agentRunning = true);
    final api = context.read<AppState>().api;
    try {
      final res = await api.runAgent(nb.id, pageId: page.id, prompt: prompt.trim(), mode: mode);
      final updatedElements = (res['page_elements'] as List<dynamic>)
          .map((e) => CanvasElementModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final added = (res['generated_elements'] as List<dynamic>)
          .map((e) => CanvasElementModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final msgs = await api.getAgentMessages(nb.id);

      if (mounted) {
        _undoStack.add(page.elements.map((e) => e.copy()).toList());
        setState(() {
          page.elements = updatedElements;
          _messages = msgs;
          _promptCtrl.clear();
        });
        context.read<AppState>().refreshUser();
        _animateAiCursor(added);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _agentRunning = false);
    }
  }

  Future<void> _runVoiceNote() async {
    final nb = _notebook;
    final page = _currentPage;
    if (nb == null || page == null || _agentRunning) return;
    final text = _voiceCtrl.text.trim().isEmpty
        ? '…remind me to email the lab results and update page ${page.pageNumber}.'
        : _voiceCtrl.text.trim();

    setState(() => _agentRunning = true);
    final api = context.read<AppState>().api;
    try {
      final res = await api.runVoiceNote(nb.id, pageId: page.id, transcript: text, style: _voiceStyle);
      final updatedElements = (res['page_elements'] as List<dynamic>)
          .map((e) => CanvasElementModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final added = (res['generated_elements'] as List<dynamic>)
          .map((e) => CanvasElementModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      final msgs = await api.getAgentMessages(nb.id);

      if (mounted) {
        _undoStack.add(page.elements.map((e) => e.copy()).toList());
        setState(() {
          page.elements = updatedElements;
          _messages = msgs;
          _voiceCtrl.clear();
        });
        context.read<AppState>().refreshUser();
        _animateAiCursor(added);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _agentRunning = false);
    }
  }

  Future<void> _pickAndInsertImage() async {
    final page = _currentPage;
    if (page == null) return;
    final files = await FilePicker.pickFiles(
      type: FileType.image,
    );
    if (files.isEmpty) return;
    final bytes = await files.first.readAsBytes();
    final b64 = base64Encode(bytes);
    final el = CanvasElementModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: 'image',
      x: 120,
      y: 120,
      width: 240,
      height: 170,
      meta: {'base64': b64, 'name': files.first.name},
      zIndex: page.elements.length + 1,
    );
    _updatePageElements([...page.elements, el]);
    setState(() {
      _selectedElementId = el.id;
      _tool = CanvasTool.select;
    });
  }

  Future<void> _editElementDialog(CanvasElementModel el) async {
    final textCtrl = TextEditingController(text: el.text);
    bool highlighted = el.highlighted;
    String fontStyle = el.fontStyle;
    String fillHex = el.fillColor;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text('Edit ${el.type}', style: const TextStyle(fontWeight: FontWeight.w700)),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: textCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(labelText: 'Content'),
                ),
                const SizedBox(height: 12),
                if (el.type == 'text') ...[
                  Row(
                    children: [
                      const Text('Font: ', style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Handwritten'),
                        selected: fontStyle == 'handwritten',
                        onSelected: (_) => setModal(() => fontStyle = 'handwritten'),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('Sans'),
                        selected: fontStyle == 'sans',
                        onSelected: (_) => setModal(() => fontStyle = 'sans'),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Yellow marker highlight'),
                    value: highlighted,
                    onChanged: (v) => setModal(() => highlighted = v),
                  ),
                ],
                if (el.type == 'sticky' || el.type == 'shape') ...[
                  const SizedBox(height: 8),
                  const Text('Fill color', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final hex in ['#FEF08A', '#FCE7F3', '#E0F2FE', '#D1FAE5', '#EDE9FE'])
                        GestureDetector(
                          onTap: () => setModal(() => fillHex = hex),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: parseHexColor(hex),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: fillHex == hex ? AppColors.ctaBlack : AppColors.border,
                                width: fillHex == hex ? 2.2 : 1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.ctaBlack, foregroundColor: Colors.white),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && _currentPage != null) {
      final updated = _currentPage!.elements.map((item) {
        if (item.id != el.id) return item;
        final copy = item.copy();
        copy.text = textCtrl.text;
        copy.highlighted = highlighted;
        copy.fontStyle = fontStyle;
        copy.fillColor = fillHex;
        return copy;
      }).toList();
      _updatePageElements(updated);
    }
  }

  Future<void> _export(String format) async {
    final nb = _notebook;
    final page = _currentPage;
    if (nb == null) return;
    try {
      final bytes = await context.read<AppState>().api.exportBytes(
            nb.id,
            format,
            pageId: page?.id,
          );
      final mime = format == 'pdf'
          ? 'application/pdf'
          : (format == 'png' ? 'image/png' : 'application/zip');
      final msg = await saveDownloadedBytes(bytes, '${nb.title}.$format', mime);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export error: $e')));
      }
    }
  }

  Future<void> _showShareDialog() async {
    final nb = _notebook;
    if (nb == null) return;
    bool isPublic = nb.isPublic;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Share notebook', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Public read-only link'),
                  subtitle: const Text('Anyone with the share slug can view all pages.'),
                  value: isPublic,
                  onChanged: (v) async {
                    final updated = await context.read<AppState>().api.updateNotebook(nb.id, {'is_public': v});
                    setState(() => _notebook = updated);
                    setModal(() => isPublic = updated.isPublic);
                  },
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '/share/${nb.shareSlug}',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: '/share/${nb.shareSlug}'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Share link copied')),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Copy'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (isPublic)
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, '/share', arguments: nb.shareSlug);
                },
                child: const Text('Preview Shared Page'),
              ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.ctaBlack, foregroundColor: Colors.white),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addPage() async {
    final nb = _notebook;
    if (nb == null) return;
    final page = await context.read<AppState>().api.createPage(
          nb.id,
          title: 'Page ${nb.pages.length + 1}',
          template: nb.defaultTemplate,
        );
    setState(() {
      nb.pages.add(page);
      _pageIndex = nb.pages.length - 1;
      _selectedElementId = null;
    });
  }

  Future<void> _deleteCurrentPage() async {
    final nb = _notebook;
    final page = _currentPage;
    if (nb == null || page == null || nb.pages.length <= 1) return;
    final api = context.read<AppState>().api;
    await api.deletePage(nb.id, page.id);
    final refreshed = await api.getNotebook(nb.id);
    if (!mounted) return;
    setState(() {
      _notebook = refreshed;
      _pageIndex = math.max(0, math.min(_pageIndex, refreshed.pages.length - 1));
      _selectedElementId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final nb = _notebook;
    final page = _currentPage;
    if (nb == null || page == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Notebook not found'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacementNamed(context, '/dashboard'),
                child: const Text('Back to Shelf'),
              ),
            ],
          ),
        ),
      );
    }

    final wide = MediaQuery.of(context).size.width > 960;
    final selectedEl = page.elements.where((e) => e.id == _selectedElementId).firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      body: Column(
        children: [
          _buildTopChrome(nb, page),
          _buildDrawingToolbar(page, selectedEl),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 2.0,
                    boundaryMargin: const EdgeInsets.all(120),
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(28),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Transform.scale(
                            scale: _zoom,
                            alignment: Alignment.topCenter,
                            child: NotebookCanvasWidget(
                              page: page,
                              activeTool: _tool,
                              activeColor: _activeColor,
                              activeStrokeWidth: _strokeWidth,
                              selectedElementId: _selectedElementId,
                              onSelectElement: (id) => setState(() => _selectedElementId = id),
                              onElementsChanged: (els) => _updatePageElements(els),
                              onEditElement: _editElementDialog,
                              aiCursorPosition: _aiCursorPos,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_showAgentPanel && wide)
                  Container(
                    width: 360,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(left: BorderSide(color: AppColors.border)),
                    ),
                    child: _buildAgentSidebar(nb, page),
                  ),
              ],
            ),
          ),
        ],
      ),
      endDrawer: !wide
          ? Drawer(
              width: 340,
              backgroundColor: Colors.white,
              child: SafeArea(child: _buildAgentSidebar(nb, page)),
            )
          : null,
    );
  }

  Widget _buildTopChrome(NotebookModel nb, PageModel page) {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back to shelf',
            onPressed: () => Navigator.pushReplacementNamed(context, '/dashboard'),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
          ),
          Text(nb.emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              nb.title,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          const SizedBox(width: 14),
          // Page switcher
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  onPressed: _pageIndex > 0 ? () => setState(() => _pageIndex--) : null,
                ),
                Text(
                  'Page ${_pageIndex + 1} of ${nb.pages.length}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  onPressed: _pageIndex < nb.pages.length - 1 ? () => setState(() => _pageIndex++) : null,
                ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                  tooltip: 'Add page',
                  icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.violet),
                  onPressed: _addPage,
                ),
                if (nb.pages.length > 1)
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                    tooltip: 'Delete page',
                    icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppColors.muted),
                    onPressed: _deleteCurrentPage,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Template dropdown
          DropdownButtonHideUnderline(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: DropdownButton<String>(
                value: page.template,
                isDense: true,
                style: const TextStyle(fontSize: 12.5, color: AppColors.ink, fontWeight: FontWeight.w600),
                items: [
                  for (final t in kAllTemplates)
                    DropdownMenuItem(value: t.id, child: Text(t.name)),
                ],
                onChanged: (val) {
                  if (val == null) return;
                  setState(() => page.template = val);
                  _saveCurrentPage();
                },
              ),
            ),
          ),
          const Spacer(),
          Icon(
            _saving ? Icons.sync_rounded : Icons.cloud_done_outlined,
            size: 16,
            color: _saving ? AppColors.amber : AppColors.emerald,
          ),
          const SizedBox(width: 5),
          Text(
            _saving ? 'Saving...' : 'Saved',
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(width: 12),
          PopupMenuButton<String>(
            onSelected: _export,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'pdf', child: Text('Export PDF')),
              PopupMenuItem(value: 'png', child: Text('Export Page PNG')),
              PopupMenuItem(value: 'zip', child: Text('Export Full ZIP')),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  Icon(Icons.download_rounded, size: 15),
                  SizedBox(width: 5),
                  Text('Export', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: _showShareDialog,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.ctaBlack,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Share', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          Builder(
            builder: (ctx) => IconButton(
              tooltip: 'Toggle AI Agent',
              icon: Icon(
                Icons.auto_awesome,
                color: _showAgentPanel ? AppColors.violet : AppColors.muted,
              ),
              onPressed: () {
                if (MediaQuery.of(ctx).size.width > 960) {
                  setState(() => _showAgentPanel = !_showAgentPanel);
                } else {
                  Scaffold.of(ctx).openEndDrawer();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawingToolbar(PageModel page, CanvasElementModel? selectedEl) {
    final tools = [
      (CanvasTool.select, Icons.near_me_outlined, 'Select'),
      (CanvasTool.pen, Icons.edit_rounded, 'Pen'),
      (CanvasTool.highlighter, Icons.brush_rounded, 'Highlight'),
      (CanvasTool.text, Icons.text_fields_rounded, 'Text'),
      (CanvasTool.sticky, Icons.sticky_note_2_outlined, 'Sticky'),
      (CanvasTool.shape, Icons.crop_square_rounded, 'Shape'),
      (CanvasTool.arrow, Icons.arrow_right_alt_rounded, 'Arrow'),
      (CanvasTool.table, Icons.table_chart_outlined, 'Table'),
      (CanvasTool.code, Icons.code_rounded, 'Code'),
      (CanvasTool.equation, Icons.functions_rounded, 'Math'),
      (CanvasTool.link, Icons.link_rounded, 'Link'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final t in tools)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Tooltip(
                  message: t.$3,
                  child: InkWell(
                    onTap: () => setState(() => _tool = t.$1),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      decoration: BoxDecoration(
                        color: _tool == t.$1 ? const Color(0xFFEDE9FE) : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            t.$2,
                            size: 16,
                            color: _tool == t.$1 ? AppColors.violet : AppColors.ink,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            t.$3,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _tool == t.$1 ? AppColors.violet : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            IconButton(
              tooltip: 'Insert Image',
              icon: const Icon(Icons.image_outlined, size: 18),
              onPressed: _pickAndInsertImage,
            ),
            const VerticalDivider(width: 18),
            for (final c in _palette)
              GestureDetector(
                onTap: () {
                  setState(() => _activeColor = c);
                  if (selectedEl != null) {
                    final hex = colorToHex(c);
                    final updated = page.elements.map((e) {
                      if (e.id != selectedEl.id) return e;
                      final copy = e.copy();
                      copy.color = hex;
                      return copy;
                    }).toList();
                    _updatePageElements(updated);
                  }
                },
                child: Container(
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _activeColor == c ? AppColors.violet : Colors.white,
                      width: 2,
                    ),
                  ),
                ),
              ),
            const VerticalDivider(width: 18),
            IconButton(
              tooltip: 'Undo',
              icon: const Icon(Icons.undo_rounded, size: 18),
              onPressed: _undoStack.isNotEmpty ? _undo : null,
            ),
            IconButton(
              tooltip: 'Redo',
              icon: const Icon(Icons.redo_rounded, size: 18),
              onPressed: _redoStack.isNotEmpty ? _redo : null,
            ),
            IconButton(
              tooltip: 'Zoom out',
              icon: const Icon(Icons.zoom_out_rounded, size: 18),
              onPressed: () => setState(() => _zoom = (_zoom - 0.1).clamp(0.6, 1.5)),
            ),
            Text('${(_zoom * 100).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            IconButton(
              tooltip: 'Zoom in',
              icon: const Icon(Icons.zoom_in_rounded, size: 18),
              onPressed: () => setState(() => _zoom = (_zoom + 0.1).clamp(0.6, 1.5)),
            ),
            if (selectedEl != null) ...[
              const VerticalDivider(width: 18),
              TextButton.icon(
                onPressed: () => _editElementDialog(selectedEl),
                icon: const Icon(Icons.edit_outlined, size: 15),
                label: const Text('Edit', style: TextStyle(fontSize: 12)),
              ),
              TextButton.icon(
                onPressed: () {
                  final updated = page.elements.where((e) => e.id != selectedEl.id).toList();
                  setState(() => _selectedElementId = null);
                  _updatePageElements(updated);
                },
                icon: const Icon(Icons.delete_outline_rounded, size: 15, color: Colors.red),
                label: const Text('Delete', style: TextStyle(fontSize: 12, color: Colors.red)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAgentSidebar(NotebookModel nb, PageModel page) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome, size: 17, color: AppColors.violet),
              const SizedBox(width: 6),
              const Text('Notebook agent', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Online',
                  style: TextStyle(color: Color(0xFF065F46), fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              _modeTab(0, 'Agent'),
              _modeTab(1, 'Browser'),
              _modeTab(2, 'Voice'),
              _modeTab(3, 'Schedule'),
            ],
          ),
        ),
        const Divider(height: 16),
        Expanded(
          child: _agentTab == 2
              ? _buildVoiceTab()
              : _agentTab == 3
                  ? _buildQuickScheduleTab(nb, page)
                  : _buildChatOrBrowserTab(isBrowser: _agentTab == 1),
        ),
      ],
    );
  }

  Widget _modeTab(int idx, String label) {
    final active = _agentTab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _agentTab = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFF5F3FF) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.violet : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatOrBrowserTab({required bool isBrowser}) {
    final chips = isBrowser
        ? [
            'best study techniques',
            'recent solar energy breakthroughs',
            'spced repetition memory research',
          ]
        : [
            'Explain the water cycle as a sketchnote',
            'Make a weekly plan from my to-dos',
            'Explain FastAPI + Flutter architecture with code',
          ];

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in chips)
                    ActionChip(
                      label: Text(c, style: const TextStyle(fontSize: 11.5)),
                      backgroundColor: AppColors.surfaceAlt,
                      onPressed: () => _runAgentPrompt(c, mode: isBrowser ? 'browser' : 'chat'),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              for (final m in _messages)
                if (m.role == 'user')
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10, left: 32),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppColors.ctaBlack,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(m.content, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                    ),
                  )
                else
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final step in m.steps)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_rounded, size: 14, color: AppColors.violet),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    step['title']?.toString() ?? '',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        if (m.steps.isNotEmpty) const SizedBox(height: 6),
                        Text(m.content, style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4)),
                        if (m.sources.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          for (final s in m.sources)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                children: [
                                  const Icon(Icons.language_rounded, size: 13, color: AppColors.indigo),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      s['title']?.toString() ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11.5, color: AppColors.indigo, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
              if (_agentRunning)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 10),
                      Text('Agent is drawing on your page...', style: TextStyle(fontSize: 12.5, color: AppColors.violet)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promptCtrl,
                  onSubmitted: (v) => _runAgentPrompt(v, mode: isBrowser ? 'browser' : 'chat'),
                  decoration: InputDecoration(
                    hintText: isBrowser ? 'Search the web & write notes…' : 'Ask the agent…',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _agentRunning
                    ? null
                    : () => _runAgentPrompt(_promptCtrl.text, mode: isBrowser ? 'browser' : 'chat'),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.violet,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.arrow_upward_rounded, size: 18),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVoiceTab() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Talk, and it takes notes', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 4),
          const Text(
            'Powered by Fish Audio transcription when configured, or instant voice dictation into handwritten cursive & sticky notes.',
            style: TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4),
          ),
          const SizedBox(height: 16),
          // Animated Multi-Color Waveform
          Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: AnimatedBuilder(
              animation: _waveCtrl,
              builder: (_, _) => Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (int i = 0; i < 22; i++)
                    Container(
                      width: 4,
                      height: 12 +
                          34 *
                              (0.5 +
                                  0.5 *
                                      math.sin((_waveCtrl.value * 2 * math.pi) + i * 0.55)),
                      decoration: BoxDecoration(
                        color: _palette[i % _palette.length],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _voiceCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Speak or type memo: “…remind me to email the lab results”',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ChoiceChip(
                label: const Text('Handwritten'),
                selected: _voiceStyle == 'handwritten',
                onSelected: (_) => setState(() => _voiceStyle = 'handwritten'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Sticky note'),
                selected: _voiceStyle == 'sticky',
                onSelected: (_) => setState(() => _voiceStyle = 'sticky'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _agentRunning ? null : _runVoiceNote,
            icon: const Icon(Icons.mic_rounded, size: 18),
            label: const Text('Transcribe to Page'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.ctaBlack,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickScheduleTab(NotebookModel nb, PageModel page) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Schedule AI updates', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 4),
          const Text(
            'Automatically run an agent prompt on this page on a schedule.',
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _schedNameCtrl,
            decoration: const InputDecoration(hintText: 'Task name (e.g. Morning AI trends)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _schedPromptCtrl,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Prompt to execute on schedule'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _schedPreset,
            items: const [
              DropdownMenuItem(value: 'Every day · 8:00', child: Text('Every day · 8:00')),
              DropdownMenuItem(value: 'Weekdays · 8:00', child: Text('Weekdays · 8:00')),
              DropdownMenuItem(value: 'Sundays · 18:00', child: Text('Sundays · 18:00')),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() {
                _schedPreset = v;
                _schedCron = v.contains('Weekdays')
                    ? '0 8 * * 1-5'
                    : (v.contains('Sundays') ? '0 18 * * 0' : '0 8 * * *');
              });
            },
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () async {
              final name = _schedNameCtrl.text.trim().isEmpty ? 'Scheduled Note Update' : _schedNameCtrl.text.trim();
              final prompt = _schedPromptCtrl.text.trim().isEmpty
                  ? 'Add a fresh daily summary sticky note'
                  : _schedPromptCtrl.text.trim();
              await context.read<AppState>().api.createSchedule(
                    notebookId: nb.id,
                    pageId: page.id,
                    name: name,
                    prompt: prompt,
                    scheduleLabel: _schedPreset,
                    cronExpr: _schedCron,
                  );
              _schedNameCtrl.clear();
              _schedPromptCtrl.clear();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Scheduled AI task created!')),
                );
              }
            },
            icon: const Icon(Icons.schedule_rounded, size: 17),
            label: const Text('Save schedule'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.ctaBlack,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.pushNamed(context, '/schedules'),
            child: const Text('Manage all scheduled tasks →'),
          ),
        ],
      ),
    );
  }
}
