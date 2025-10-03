import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;


abstract class WhiteboardStore {
  Future<void> saveBoard(String boardId, List<Map<String, dynamic>> json);
  Future<List<Map<String, dynamic>>?> loadBoard(String boardId);
}

class LocalPrefsStore implements WhiteboardStore {
  static String _key(String boardId) => 'wb.$boardId.v1';

  @override
  Future<void> saveBoard(String boardId, List<Map<String, dynamic>> json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(boardId), jsonEncode(json));
  }

  @override
  Future<List<Map<String, dynamic>>?> loadBoard(String boardId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(boardId));
    if (raw == null || raw.isEmpty) return null;
    final List data = jsonDecode(raw) as List;
    return data.cast<Map<String, dynamic>>();
  }
}

class ApiStore implements WhiteboardStore {
  final String baseUrl;
  final String? authToken;

  ApiStore({required this.baseUrl, this.authToken});

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

  @override
  Future<void> saveBoard(String boardId, List<Map<String, dynamic>> json) async {
    final uri = Uri.parse('$baseUrl/boards/$boardId');
    final body = jsonEncode({
      'items': json,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    final res = await http.put(uri, headers: _headers, body: body);
    if (res.statusCode >= 400) {
      throw Exception('API save failed: ${res.statusCode} ${res.body}');
    }
  }

  @override
  Future<List<Map<String, dynamic>>?> loadBoard(String boardId) async {
    final uri = Uri.parse('$baseUrl/boards/$boardId');
    final res = await http.get(uri, headers: _headers);
    if (res.statusCode == 404) return null;
    if (res.statusCode >= 400) {
      throw Exception('API load failed: ${res.statusCode} ${res.body}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final items = (data['items'] as List?)?.cast<Map<String, dynamic>>();
    return items;
  }
}