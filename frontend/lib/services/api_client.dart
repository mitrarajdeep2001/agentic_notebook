import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

import '../models/models.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiClient {
  String baseUrl;
  String? token;

  ApiClient({this.baseUrl = 'http://127.0.0.1:8000', this.token});

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  dynamic _decode(http.Response resp) {
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      if (resp.body.isEmpty) return null;
      return jsonDecode(resp.body);
    }
    String detail = 'Request failed (${resp.statusCode})';
    try {
      final parsed = jsonDecode(resp.body);
      if (parsed is Map && parsed['detail'] != null) {
        detail = parsed['detail'].toString();
      }
    } catch (_) {}
    throw ApiException(resp.statusCode, detail);
  }

  Future<(String, UserModel)> register(String fullName, String email, String password) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/auth/register'),
      headers: _headers,
      body: jsonEncode({'full_name': fullName, 'email': email, 'password': password}),
    );
    final data = _decode(resp);
    return (data['access_token'].toString(), UserModel.fromJson(data['user']));
  }

  Future<(String, UserModel)> login(String email, String password) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: _headers,
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = _decode(resp);
    return (data['access_token'].toString(), UserModel.fromJson(data['user']));
  }

  Future<(String, UserModel)> demoLogin() async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/auth/demo'),
      headers: _headers,
    );
    final data = _decode(resp);
    return (data['access_token'].toString(), UserModel.fromJson(data['user']));
  }

  Future<UserModel> getMe() async {
    final resp = await http.get(Uri.parse('$baseUrl/api/auth/me'), headers: _headers);
    return UserModel.fromJson(_decode(resp));
  }

  Future<List<NotebookModel>> listNotebooks() async {
    final resp = await http.get(Uri.parse('$baseUrl/api/notebooks'), headers: _headers);
    final data = _decode(resp) as List<dynamic>;
    return data.map((e) => NotebookModel.fromJson(e)).toList();
  }

  Future<NotebookModel> createNotebook({
    required String title,
    required String emoji,
    required String coverStyle,
    required String defaultTemplate,
  }) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/notebooks'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'emoji': emoji,
        'cover_style': coverStyle,
        'default_template': defaultTemplate,
      }),
    );
    return NotebookModel.fromJson(_decode(resp));
  }

  Future<NotebookModel> getNotebook(String notebookId) async {
    final resp = await http.get(Uri.parse('$baseUrl/api/notebooks/$notebookId'), headers: _headers);
    return NotebookModel.fromJson(_decode(resp));
  }

  Future<NotebookModel> updateNotebook(String notebookId, Map<String, dynamic> patch) async {
    final resp = await http.patch(
      Uri.parse('$baseUrl/api/notebooks/$notebookId'),
      headers: _headers,
      body: jsonEncode(patch),
    );
    return NotebookModel.fromJson(_decode(resp));
  }

  Future<void> deleteNotebook(String notebookId) async {
    final resp = await http.delete(Uri.parse('$baseUrl/api/notebooks/$notebookId'), headers: _headers);
    _decode(resp);
  }

  Future<PageModel> createPage(String notebookId, {String title = 'Untitled Page', String? template}) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/notebooks/$notebookId/pages'),
      headers: _headers,
      body: jsonEncode({
        'title': title,
        'template': ?template,
      }),
    );
    return PageModel.fromJson(_decode(resp));
  }

  Future<PageModel> updatePage(
    String notebookId,
    String pageId, {
    String? title,
    String? template,
    List<CanvasElementModel>? elements,
    String? backgroundColor,
  }) async {
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title;
    if (template != null) body['template'] = template;
    if (elements != null) body['elements'] = elements.map((e) => e.toJson()).toList();
    if (backgroundColor != null) body['background_color'] = backgroundColor;

    final resp = await http.patch(
      Uri.parse('$baseUrl/api/notebooks/$notebookId/pages/$pageId'),
      headers: _headers,
      body: jsonEncode(body),
    );
    return PageModel.fromJson(_decode(resp));
  }

  Future<void> deletePage(String notebookId, String pageId) async {
    final resp = await http.delete(
      Uri.parse('$baseUrl/api/notebooks/$notebookId/pages/$pageId'),
      headers: _headers,
    );
    _decode(resp);
  }

  Future<List<AgentMessageModel>> getAgentMessages(String notebookId) async {
    final resp = await http.get(
      Uri.parse('$baseUrl/api/notebooks/$notebookId/agent/messages'),
      headers: _headers,
    );
    final data = _decode(resp) as List<dynamic>;
    return data.map((e) => AgentMessageModel.fromJson(e)).toList();
  }

  Future<Map<String, dynamic>> runAgent(
    String notebookId, {
    required String pageId,
    required String prompt,
    String mode = 'chat',
  }) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/notebooks/$notebookId/agent/run'),
      headers: _headers,
      body: jsonEncode({
        'page_id': pageId,
        'prompt': prompt,
        'mode': mode,
        'append_to_page': true,
      }),
    );
    return Map<String, dynamic>.from(_decode(resp));
  }

  Future<Map<String, dynamic>> runVoiceNote(
    String notebookId, {
    required String pageId,
    required String transcript,
    String style = 'handwritten',
  }) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/notebooks/$notebookId/agent/voice'),
      headers: _headers,
      body: jsonEncode({
        'page_id': pageId,
        'transcript': transcript,
        'style': style,
      }),
    );
    return Map<String, dynamic>.from(_decode(resp));
  }

  Future<List<ScheduledTaskModel>> listSchedules() async {
    final resp = await http.get(Uri.parse('$baseUrl/api/schedules'), headers: _headers);
    final data = _decode(resp) as List<dynamic>;
    return data.map((e) => ScheduledTaskModel.fromJson(e)).toList();
  }

  Future<ScheduledTaskModel> createSchedule({
    required String notebookId,
    String? pageId,
    required String name,
    required String prompt,
    required String scheduleLabel,
    required String cronExpr,
  }) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/schedules'),
      headers: _headers,
      body: jsonEncode({
        'notebook_id': notebookId,
        'page_id': pageId,
        'name': name,
        'prompt': prompt,
        'schedule_label': scheduleLabel,
        'cron_expr': cronExpr,
        'enabled': true,
      }),
    );
    return ScheduledTaskModel.fromJson(_decode(resp));
  }

  Future<ScheduledTaskModel> updateSchedule(String taskId, Map<String, dynamic> patch) async {
    final resp = await http.patch(
      Uri.parse('$baseUrl/api/schedules/$taskId'),
      headers: _headers,
      body: jsonEncode(patch),
    );
    return ScheduledTaskModel.fromJson(_decode(resp));
  }

  Future<void> deleteSchedule(String taskId) async {
    final resp = await http.delete(Uri.parse('$baseUrl/api/schedules/$taskId'), headers: _headers);
    _decode(resp);
  }

  Future<TaskRunModel> runScheduleNow(String taskId) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/api/schedules/$taskId/run'),
      headers: _headers,
    );
    return TaskRunModel.fromJson(_decode(resp));
  }

  Future<Uint8List> exportBytes(String notebookId, String format, {String? pageId}) async {
    final query = pageId != null ? '?page_id=$pageId' : '';
    final resp = await http.get(
      Uri.parse('$baseUrl/api/notebooks/$notebookId/export/$format$query'),
      headers: _headers,
    );
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return resp.bodyBytes;
    }
    throw ApiException(resp.statusCode, 'Export failed (${resp.statusCode})');
  }

  Future<NotebookModel> getSharedNotebook(String slug) async {
    final resp = await http.get(Uri.parse('$baseUrl/api/share/$slug'));
    final data = _decode(resp);
    return NotebookModel(
      id: data['id'] ?? '',
      userId: '',
      title: data['title'] ?? 'Shared Notebook',
      emoji: data['emoji'] ?? '📓',
      coverStyle: data['cover_style'] ?? 'violet',
      defaultTemplate: data['default_template'] ?? 'dotted',
      isPublic: true,
      shareSlug: data['share_slug'] ?? slug,
      pageCount: (data['pages'] as List?)?.length ?? 0,
      createdAt: data['updated_at'] ?? '',
      updatedAt: data['updated_at'] ?? '',
      pages: (data['pages'] as List<dynamic>? ?? [])
          .map((p) => PageModel.fromJson(Map<String, dynamic>.from(p)))
          .toList(),
    );
  }

  Future<UserModel> updateSettings(Map<String, dynamic> patch) async {
    final resp = await http.patch(
      Uri.parse('$baseUrl/api/settings'),
      headers: _headers,
      body: jsonEncode(patch),
    );
    return UserModel.fromJson(_decode(resp));
  }
}
