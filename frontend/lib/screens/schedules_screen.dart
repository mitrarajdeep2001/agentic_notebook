import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class SchedulesScreen extends StatefulWidget {
  const SchedulesScreen({super.key});

  @override
  State<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends State<SchedulesScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    await app.refreshNotebooks();
    await app.refreshSchedules();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _createDialog() async {
    final app = context.read<AppState>();
    if (app.notebooks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a notebook first before scheduling tasks.')),
      );
      return;
    }

    final nameCtrl = TextEditingController();
    final promptCtrl = TextEditingController();
    String notebookId = app.notebooks.first.id;
    String scheduleLabel = 'Weekdays · 8:00';
    String cronExpr = '0 8 * * 1-5';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('New scheduled AI task', style: TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Task name', hintText: 'Morning AI trends'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: notebookId,
                  decoration: const InputDecoration(labelText: 'Target notebook'),
                  items: [
                    for (final nb in app.notebooks)
                      DropdownMenuItem(value: nb.id, child: Text('${nb.emoji} ${nb.title}')),
                  ],
                  onChanged: (v) => setModal(() => notebookId = v ?? notebookId),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: scheduleLabel,
                  decoration: const InputDecoration(labelText: 'Cadence'),
                  items: const [
                    DropdownMenuItem(value: 'Every day · 6:30', child: Text('Every day · 6:30')),
                    DropdownMenuItem(value: 'Weekdays · 8:00', child: Text('Weekdays · 8:00')),
                    DropdownMenuItem(value: 'Sundays · 18:00', child: Text('Sundays · 18:00')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setModal(() {
                      scheduleLabel = v;
                      cronExpr = v.contains('Weekdays')
                          ? '0 8 * * 1-5'
                          : (v.contains('Sundays') ? '0 18 * * 0' : '30 6 * * *');
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: promptCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'AI prompt',
                    hintText: 'Summarize top research takeaways on page 1',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.ctaBlack, foregroundColor: Colors.white),
              child: const Text('Create task'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      await app.api.createSchedule(
        notebookId: notebookId,
        name: nameCtrl.text.trim().isEmpty ? 'Scheduled Note Task' : nameCtrl.text.trim(),
        prompt: promptCtrl.text.trim().isEmpty ? 'Create a daily summary sticky note' : promptCtrl.text.trim(),
        scheduleLabel: scheduleLabel,
        cronExpr: cronExpr,
      );
      await app.refreshSchedules();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Scheduled AI Tasks', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              onPressed: _createDialog,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('New schedule'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.ctaBlack,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: ListView.separated(
                  padding: const EdgeInsets.all(24),
                  itemCount: app.schedules.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (_, idx) => _taskCard(app.schedules[idx]),
                ),
              ),
            ),
    );
  }

  Widget _taskCard(ScheduledTaskModel task) {
    final app = context.read<AppState>();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: task.enabled ? AppColors.emerald : AppColors.muted,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(task.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(task.scheduleLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 10),
              Switch(
                value: task.enabled,
                onChanged: (v) async {
                  await app.api.updateSchedule(task.id, {'enabled': v});
                  await app.refreshSchedules();
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Target: ${task.notebookTitle}  ·  Prompt: “${task.prompt}”',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: () async {
                  final run = await app.api.runScheduleNow(task.id);
                  await app.refreshSchedules();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Ran "${task.name}": added ${run.elementsAdded} elements')),
                    );
                  }
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 17),
                label: const Text('Run now'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.ctaBlack,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/notebook', arguments: task.notebookId),
                child: const Text('Open notebook'),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Delete schedule',
                onPressed: () async {
                  await app.api.deleteSchedule(task.id);
                  await app.refreshSchedules();
                },
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.red, size: 19),
              ),
            ],
          ),
          if (task.runs.isNotEmpty) ...[
            const Divider(height: 22),
            const Text('Recent runs', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.muted)),
            const SizedBox(height: 6),
            for (final r in task.runs.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      r.status == 'success' ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                      size: 14,
                      color: r.status == 'success' ? AppColors.emerald : Colors.red,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${r.summary} (+${r.elementsAdded} elements, ${r.durationMs}ms)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
