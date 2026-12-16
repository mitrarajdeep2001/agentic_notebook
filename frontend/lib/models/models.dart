import 'package:flutter/material.dart';

class PageTemplateInfo {
  final String id;
  final String name;
  final String description;
  final String category;

  const PageTemplateInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
  });
}

const List<PageTemplateInfo> kAllTemplates = [
  PageTemplateInfo(id: 'blank', name: 'Blank', description: 'A clean page with no guides', category: 'Basic'),
  PageTemplateInfo(id: 'lined', name: 'Lined', description: 'Ruled lines for writing', category: 'Basic'),
  PageTemplateInfo(id: 'grid', name: 'Grid', description: 'Squares for sketches and tables', category: 'Basic'),
  PageTemplateInfo(id: 'dotted', name: 'Dotted', description: 'Dot grid for bullet journaling', category: 'Basic'),
  PageTemplateInfo(id: 'daily_planner', name: 'Daily planner', description: 'Schedule, priorities and to-dos', category: 'Planners'),
  PageTemplateInfo(id: 'weekly_planner', name: 'Weekly planner', description: 'Seven days at a glance', category: 'Planners'),
  PageTemplateInfo(id: 'monthly_planner', name: 'Monthly planner', description: 'Calendar grid with goals', category: 'Planners'),
  PageTemplateInfo(id: 'content_planner', name: 'Content planner', description: 'Ideas, platforms and status', category: 'Creators'),
  PageTemplateInfo(id: 'brainstorm', name: 'Brainstorm', description: 'Mind map around one idea', category: 'Creators'),
  PageTemplateInfo(id: 'idea_journal', name: 'Idea journal', description: 'Capture sparks as cards', category: 'Creators'),
  PageTemplateInfo(id: 'study_notes', name: 'Study notes', description: 'Headings, key points, recap', category: 'Learning'),
  PageTemplateInfo(id: 'cornell_notes', name: 'Cornell notes', description: 'Cues, notes and summary', category: 'Learning'),
  PageTemplateInfo(id: 'research', name: 'Research', description: 'Question, sources, findings', category: 'Learning'),
  PageTemplateInfo(id: 'project_plan', name: 'Project plan', description: 'Milestones and a task board', category: 'Developers'),
  PageTemplateInfo(id: 'technical_notes', name: 'Technical notes', description: 'Context, code and decisions', category: 'Developers'),
];

class CoverStyleInfo {
  final String id;
  final String label;
  final List<Color> colors;

  const CoverStyleInfo(this.id, this.label, this.colors);
}

const List<CoverStyleInfo> kCoverStyles = [
  CoverStyleInfo('violet', 'Violet', [Color(0xFF6366F1), Color(0xFF8B5CF6)]),
  CoverStyleInfo('ocean', 'Ocean', [Color(0xFF0284C7), Color(0xFF06B6D4)]),
  CoverStyleInfo('emerald', 'Emerald', [Color(0xFF059669), Color(0xFF10B981)]),
  CoverStyleInfo('amber', 'Amber', [Color(0xFFD97706), Color(0xFFF59E0B)]),
  CoverStyleInfo('rose', 'Rose', [Color(0xFFE11D48), Color(0xFFD946EF)]),
  CoverStyleInfo('slate', 'Obsidian', [Color(0xFF1E293B), Color(0xFF0F172A)]),
];

CoverStyleInfo getCoverStyle(String id) {
  return kCoverStyles.firstWhere((c) => c.id == id, orElse: () => kCoverStyles.first);
}

class UserModel {
  final String id;
  final String email;
  final String fullName;
  final String authProvider;
  final String plan;
  final int aiGenerationsUsed;
  final int aiGenerationsLimit;
  final bool byoBackendEnabled;
  final String byoServerUrl;
  final bool hasOpenAiKey;
  final bool hasGeminiKey;
  final bool hasBrowserbaseKey;
  final bool hasFishAudioKey;
  final String createdAt;

  UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    required this.authProvider,
    required this.plan,
    required this.aiGenerationsUsed,
    required this.aiGenerationsLimit,
    required this.byoBackendEnabled,
    required this.byoServerUrl,
    required this.hasOpenAiKey,
    required this.hasGeminiKey,
    required this.hasBrowserbaseKey,
    required this.hasFishAudioKey,
    required this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: j['id'] ?? '',
        email: j['email'] ?? '',
        fullName: j['full_name'] ?? '',
        authProvider: j['auth_provider'] ?? 'email',
        plan: j['plan'] ?? 'free',
        aiGenerationsUsed: j['ai_generations_used'] ?? 0,
        aiGenerationsLimit: j['ai_generations_limit'] ?? 5,
        byoBackendEnabled: j['byo_backend_enabled'] ?? false,
        byoServerUrl: j['byo_server_url'] ?? '',
        hasOpenAiKey: j['has_openai_key'] ?? false,
        hasGeminiKey: j['has_gemini_key'] ?? false,
        hasBrowserbaseKey: j['has_browserbase_key'] ?? false,
        hasFishAudioKey: j['has_fish_audio_key'] ?? false,
        createdAt: j['created_at'] ?? '',
      );
}

class CanvasElementModel {
  String id;
  String type;
  double x;
  double y;
  double width;
  double height;
  double rotation;
  String color;
  String fillColor;
  double strokeWidth;
  String text;
  String fontStyle;
  double fontSize;
  bool highlighted;
  String highlightColor;
  List<Map<String, double>> points;
  String shapeKind;
  List<List<String>> rows;
  String language;
  String latex;
  String url;
  Map<String, dynamic> meta;
  int zIndex;

  CanvasElementModel({
    required this.id,
    required this.type,
    this.x = 40,
    this.y = 40,
    this.width = 200,
    this.height = 90,
    this.rotation = 0,
    this.color = '#111827',
    this.fillColor = '#FEF08A',
    this.strokeWidth = 2.5,
    this.text = '',
    this.fontStyle = 'sans',
    this.fontSize = 15,
    this.highlighted = false,
    this.highlightColor = '#FEF08A',
    this.points = const [],
    this.shapeKind = 'rounded',
    this.rows = const [],
    this.language = 'python',
    this.latex = '',
    this.url = '',
    this.meta = const {},
    this.zIndex = 0,
  });

  factory CanvasElementModel.fromJson(Map<String, dynamic> j) {
    final rawPts = (j['points'] as List<dynamic>? ?? [])
        .map((p) => {
              'x': (p['x'] as num?)?.toDouble() ?? 0.0,
              'y': (p['y'] as num?)?.toDouble() ?? 0.0,
            })
        .toList();
    final rawRows = (j['rows'] as List<dynamic>? ?? [])
        .map((r) => (r as List<dynamic>).map((c) => c.toString()).toList())
        .toList();
    return CanvasElementModel(
      id: j['id']?.toString() ?? '',
      type: j['type']?.toString() ?? 'text',
      x: (j['x'] as num?)?.toDouble() ?? 40.0,
      y: (j['y'] as num?)?.toDouble() ?? 40.0,
      width: (j['width'] as num?)?.toDouble() ?? 200.0,
      height: (j['height'] as num?)?.toDouble() ?? 90.0,
      rotation: (j['rotation'] as num?)?.toDouble() ?? 0.0,
      color: j['color']?.toString() ?? '#111827',
      fillColor: j['fill_color']?.toString() ?? '#FEF08A',
      strokeWidth: (j['stroke_width'] as num?)?.toDouble() ?? 2.5,
      text: j['text']?.toString() ?? '',
      fontStyle: j['font_style']?.toString() ?? 'sans',
      fontSize: (j['font_size'] as num?)?.toDouble() ?? 15.0,
      highlighted: j['highlighted'] == true,
      highlightColor: j['highlight_color']?.toString() ?? '#FEF08A',
      points: rawPts,
      shapeKind: j['shape_kind']?.toString() ?? 'rounded',
      rows: rawRows,
      language: j['language']?.toString() ?? 'python',
      latex: j['latex']?.toString() ?? '',
      url: j['url']?.toString() ?? '',
      meta: Map<String, dynamic>.from(j['meta'] ?? {}),
      zIndex: (j['z_index'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'rotation': rotation,
        'color': color,
        'fill_color': fillColor,
        'stroke_width': strokeWidth,
        'text': text,
        'font_style': fontStyle,
        'font_size': fontSize,
        'highlighted': highlighted,
        'highlight_color': highlightColor,
        'points': points,
        'shape_kind': shapeKind,
        'rows': rows,
        'language': language,
        'latex': latex,
        'url': url,
        'meta': meta,
        'z_index': zIndex,
      };

  CanvasElementModel copy() => CanvasElementModel.fromJson(toJson());
}

class PageModel {
  String id;
  String notebookId;
  int pageNumber;
  String title;
  String template;
  List<CanvasElementModel> elements;
  String backgroundColor;
  String createdAt;
  String updatedAt;

  PageModel({
    required this.id,
    required this.notebookId,
    required this.pageNumber,
    required this.title,
    required this.template,
    required this.elements,
    required this.backgroundColor,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PageModel.fromJson(Map<String, dynamic> j) => PageModel(
        id: j['id'] ?? '',
        notebookId: j['notebook_id'] ?? '',
        pageNumber: j['page_number'] ?? 1,
        title: j['title'] ?? 'Untitled Page',
        template: j['template'] ?? 'dotted',
        elements: (j['elements'] as List<dynamic>? ?? [])
            .map((e) => CanvasElementModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        backgroundColor: j['background_color'] ?? '#FFFFFF',
        createdAt: j['created_at'] ?? '',
        updatedAt: j['updated_at'] ?? '',
      );
}

class NotebookModel {
  String id;
  String userId;
  String title;
  String emoji;
  String coverStyle;
  String defaultTemplate;
  bool isPublic;
  String shareSlug;
  int pageCount;
  String createdAt;
  String updatedAt;
  List<PageModel> pages;

  NotebookModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.emoji,
    required this.coverStyle,
    required this.defaultTemplate,
    required this.isPublic,
    required this.shareSlug,
    required this.pageCount,
    required this.createdAt,
    required this.updatedAt,
    required this.pages,
  });

  factory NotebookModel.fromJson(Map<String, dynamic> j) => NotebookModel(
        id: j['id'] ?? '',
        userId: j['user_id'] ?? '',
        title: j['title'] ?? 'Notebook',
        emoji: j['emoji'] ?? '📓',
        coverStyle: j['cover_style'] ?? 'violet',
        defaultTemplate: j['default_template'] ?? 'dotted',
        isPublic: j['is_public'] == true,
        shareSlug: j['share_slug'] ?? '',
        pageCount: j['page_count'] ?? (j['pages'] as List?)?.length ?? 0,
        createdAt: j['created_at'] ?? '',
        updatedAt: j['updated_at'] ?? '',
        pages: (j['pages'] as List<dynamic>? ?? [])
            .map((p) => PageModel.fromJson(Map<String, dynamic>.from(p)))
            .toList(),
      );
}

class AgentMessageModel {
  final String id;
  final String role;
  final String mode;
  final String content;
  final List<Map<String, dynamic>> steps;
  final List<CanvasElementModel> generatedElements;
  final List<Map<String, dynamic>> sources;
  final String createdAt;

  AgentMessageModel({
    required this.id,
    required this.role,
    required this.mode,
    required this.content,
    required this.steps,
    required this.generatedElements,
    required this.sources,
    required this.createdAt,
  });

  factory AgentMessageModel.fromJson(Map<String, dynamic> j) => AgentMessageModel(
        id: j['id'] ?? '',
        role: j['role'] ?? 'assistant',
        mode: j['mode'] ?? 'chat',
        content: j['content'] ?? '',
        steps: (j['steps'] as List<dynamic>? ?? [])
            .map((s) => Map<String, dynamic>.from(s))
            .toList(),
        generatedElements: (j['generated_elements'] as List<dynamic>? ?? [])
            .map((e) => CanvasElementModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        sources: (j['sources'] as List<dynamic>? ?? [])
            .map((s) => Map<String, dynamic>.from(s))
            .toList(),
        createdAt: j['created_at'] ?? '',
      );
}

class TaskRunModel {
  final String id;
  final String status;
  final String summary;
  final int elementsAdded;
  final int durationMs;
  final String ranAt;

  TaskRunModel({
    required this.id,
    required this.status,
    required this.summary,
    required this.elementsAdded,
    required this.durationMs,
    required this.ranAt,
  });

  factory TaskRunModel.fromJson(Map<String, dynamic> j) => TaskRunModel(
        id: j['id'] ?? '',
        status: j['status'] ?? 'success',
        summary: j['summary'] ?? '',
        elementsAdded: j['elements_added'] ?? 0,
        durationMs: j['duration_ms'] ?? 0,
        ranAt: j['ran_at'] ?? '',
      );
}

class ScheduledTaskModel {
  final String id;
  final String notebookId;
  final String notebookTitle;
  final String? pageId;
  final String name;
  final String prompt;
  final String scheduleLabel;
  final String cronExpr;
  final bool enabled;
  final String lastStatus;
  final String? lastRunAt;
  final List<TaskRunModel> runs;

  ScheduledTaskModel({
    required this.id,
    required this.notebookId,
    required this.notebookTitle,
    required this.pageId,
    required this.name,
    required this.prompt,
    required this.scheduleLabel,
    required this.cronExpr,
    required this.enabled,
    required this.lastStatus,
    required this.lastRunAt,
    required this.runs,
  });

  factory ScheduledTaskModel.fromJson(Map<String, dynamic> j) => ScheduledTaskModel(
        id: j['id'] ?? '',
        notebookId: j['notebook_id'] ?? '',
        notebookTitle: j['notebook_title'] ?? 'Notebook',
        pageId: j['page_id'],
        name: j['name'] ?? '',
        prompt: j['prompt'] ?? '',
        scheduleLabel: j['schedule_label'] ?? '',
        cronExpr: j['cron_expr'] ?? '0 8 * * *',
        enabled: j['enabled'] == true,
        lastStatus: j['last_status'] ?? 'pending',
        lastRunAt: j['last_run_at'],
        runs: (j['runs'] as List<dynamic>? ?? [])
            .map((r) => TaskRunModel.fromJson(Map<String, dynamic>.from(r)))
            .toList(),
      );
}
