import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/canvas_widget.dart';

class SharedNotebookScreen extends StatefulWidget {
  final String slug;

  const SharedNotebookScreen({super.key, required this.slug});

  @override
  State<SharedNotebookScreen> createState() => _SharedNotebookScreenState();
}

class _SharedNotebookScreenState extends State<SharedNotebookScreen> {
  NotebookModel? _notebook;
  int _pageIndex = 0;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final nb = await context.read<AppState>().api.getSharedNotebook(widget.slug);
      if (mounted) setState(() { _notebook = nb; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null || _notebook == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('404 — Shared notebook not found', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(_error ?? '', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacementNamed(context, '/'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.ctaBlack, foregroundColor: Colors.white),
                child: const Text('Go to Agentic Notebook'),
              ),
            ],
          ),
        ),
      );
    }

    final nb = _notebook!;
    final page = nb.pages[_pageIndex];

    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Row(
          children: [
            Text(nb.emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text(nb.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFEDE9FE),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text('Read-only share', style: TextStyle(fontSize: 11, color: AppColors.violet, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _pageIndex > 0 ? () => setState(() => _pageIndex--) : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Center(child: Text('Page ${_pageIndex + 1} of ${nb.pages.length}', style: const TextStyle(fontWeight: FontWeight.w600))),
          IconButton(
            onPressed: _pageIndex < nb.pages.length - 1 ? () => setState(() => _pageIndex++) : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: NotebookCanvasWidget(
              page: page,
              activeTool: CanvasTool.select,
              activeColor: AppColors.ink,
              activeStrokeWidth: 2.5,
              selectedElementId: null,
              onSelectElement: (_) {},
              onElementsChanged: (_) {},
              readOnly: true,
            ),
          ),
        ),
      ),
    );
  }
}
