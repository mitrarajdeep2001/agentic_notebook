import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/api_client.dart';

class AppState extends ChangeNotifier {
  final ApiClient api = ApiClient();

  UserModel? user;
  List<NotebookModel> notebooks = [];
  List<ScheduledTaskModel> schedules = [];
  bool initialized = false;
  bool loading = false;

  bool get isAuthenticated => user != null && (api.token?.isNotEmpty ?? false);

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString('backend_url');
    if (savedUrl != null && savedUrl.isNotEmpty) {
      api.baseUrl = savedUrl;
    }
    final savedToken = prefs.getString('auth_token');
    if (savedToken != null && savedToken.isNotEmpty) {
      api.token = savedToken;
      try {
        user = await api.getMe();
        await refreshNotebooks();
      } catch (_) {
        api.token = null;
        user = null;
        await prefs.remove('auth_token');
      }
    }
    initialized = true;
    notifyListeners();
  }

  Future<void> _saveToken(String token, UserModel u) async {
    api.token = token;
    user = u;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    notifyListeners();
  }

  Future<void> register(String fullName, String email, String password) async {
    loading = true;
    notifyListeners();
    try {
      final (tok, u) = await api.register(fullName, email, password);
      await _saveToken(tok, u);
      await refreshNotebooks();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    loading = true;
    notifyListeners();
    try {
      final (tok, u) = await api.login(email, password);
      await _saveToken(tok, u);
      await refreshNotebooks();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> demoLogin() async {
    loading = true;
    notifyListeners();
    try {
      final (tok, u) = await api.demoLogin();
      await _saveToken(tok, u);
      await refreshNotebooks();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    api.token = null;
    user = null;
    notebooks = [];
    schedules = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    notifyListeners();
  }

  Future<void> refreshUser() async {
    if (!isAuthenticated) return;
    user = await api.getMe();
    notifyListeners();
  }

  Future<void> refreshNotebooks() async {
    if (!isAuthenticated) return;
    notebooks = await api.listNotebooks();
    notifyListeners();
  }

  Future<void> refreshSchedules() async {
    if (!isAuthenticated) return;
    schedules = await api.listSchedules();
    notifyListeners();
  }

  Future<NotebookModel> createNotebook({
    required String title,
    required String emoji,
    required String coverStyle,
    required String defaultTemplate,
  }) async {
    final nb = await api.createNotebook(
      title: title,
      emoji: emoji,
      coverStyle: coverStyle,
      defaultTemplate: defaultTemplate,
    );
    await refreshNotebooks();
    return nb;
  }

  Future<void> deleteNotebook(String id) async {
    await api.deleteNotebook(id);
    notebooks.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  Future<void> updateSettings(Map<String, dynamic> patch) async {
    user = await api.updateSettings(patch);
    notifyListeners();
  }

  Future<void> setBackendUrl(String url) async {
    api.baseUrl = url.trim().replaceAll(RegExp(r'/$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('backend_url', api.baseUrl);
    notifyListeners();
  }
}
