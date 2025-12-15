import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/task.dart';

class TaskApiService {
  // Supabase config
  static const String _baseUrl = 'https://diefdlrsrymgdofgknfd.supabase.co';
  static const String _apiKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRpZWZkbHJzcnltZ2RvZmdrbmZkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQ1NzkxODEsImV4cCI6MjA4MDE1NTE4MX0.xFmwJ3SmOLstixOXX2ma4LTrpsYNnsZ-fnxRP0ZDxyk';

  final http.Client _client;
  String? _accessToken;

  /// Constructor (support MockClient)
  TaskApiService({http.Client? client}) : _client = client ?? http.Client();

  // =========================================================
  // HEADERS
  // =========================================================
  Map<String, String> _getHeaders({
    bool includeAuth = true,
    bool returnRepresentation = false,
  }) {
    final headers = <String, String>{
      'apikey': _apiKey,
      'Content-Type': 'application/json',
    };

    if (includeAuth && _accessToken != null) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }

    if (returnRepresentation) {
      headers['Prefer'] = 'return=representation';
    }

    return headers;
  }

  // =========================================================
  // AUTHENTICATION
  // =========================================================

  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/auth/v1/token?grant_type=password'),
        headers: _getHeaders(includeAuth: false),
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _accessToken = data['access_token'];
        await _saveSession(data);
        return data;
      }
      return null;
    } catch (e) {
      print('Login error: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> register(String email, String password) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/auth/v1/signup'),
        headers: _getHeaders(includeAuth: false),
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _accessToken = data['access_token'];
        await _saveSession(data);
        return data;
      }
      return null;
    } catch (e) {
      print('Register error: $e');
      return null;
    }
  }

  Future<Map<String, String>?> loadSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      final userId = prefs.getString('user_id');
      final email = prefs.getString('user_email');

      if (token != null && userId != null && email != null) {
        _accessToken = token;
        return {'token': token, 'userId': userId, 'email': email};
      }
      return null;
    } catch (e) {
      print('Load session error: $e');
      return null;
    }
  }

  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      _accessToken = null;
    } catch (e) {
      print('Logout error: $e');
    }
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('access_token', data['access_token']);
      await prefs.setString('user_id', data['user']['id'].toString());
      await prefs.setString('user_email', data['user']['email']);
    } catch (e) {
      print('Save session error: $e');
    }
  }

  // =========================================================
  // TASK OPERATIONS
  // =========================================================

  Future<List<Task>> getTasks() async {
    try {
      final response = await _client.get(
        Uri.parse('$_baseUrl/rest/v1/tasks?select=*&order=created_at.desc'),
        headers: _getHeaders(),
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        return data
            .map((e) => Task.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    } catch (e) {
      print('Get tasks error: $e');
      return [];
    }
  }

  Future<Task?> createTask(Task task) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/rest/v1/tasks'),
        headers: _getHeaders(returnRepresentation: true),
        body: jsonEncode(task.toJson()),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return Task.fromJson(Map<String, dynamic>.from(data[0]));
      }
      return null;
    } catch (e) {
      print('Create task error: $e');
      return null;
    }
  }

  Future<bool> updateTask(Task task) async {
    if (task.serverId == null) return false;

    try {
      final response = await _client.patch(
        Uri.parse('$_baseUrl/rest/v1/tasks?id=eq.${task.serverId}'),
        headers: _getHeaders(),
        body: jsonEncode(task.toJson()),
      );

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print('Update task error: $e');
      return false;
    }
  }

  Future<bool> deleteTask(int serverId) async {
    try {
      final response = await _client.delete(
        Uri.parse('$_baseUrl/rest/v1/tasks?id=eq.$serverId'),
        headers: _getHeaders(),
      );

      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print('Delete task error: $e');
      return false;
    }
  }
}
