import 'dart:convert';
import 'package:http/http.dart' as http;

class BoardApi {
  static const baseUrl = 'http://localhost:3000';

  // Save a board
  static Future<void> saveBoard(
    String name,
    List<Map<String, dynamic>> strokes,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/boards'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'strokes': strokes}),
    );
    if (response.statusCode != 200) throw Exception('Failed to save board');
  }

  // Load all boards
  static Future<List<dynamic>> loadBoards() async {
    final response = await http.get(Uri.parse('$baseUrl/boards'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load boards');
    }
  }

  // Load one board
  static Future<Map<String, dynamic>> loadBoard(String id) async {
    final response = await http.get(Uri.parse('$baseUrl/boards/$id'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load board');
    }
  }
}
