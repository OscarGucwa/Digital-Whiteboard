import 'dart:async';
import 'dart:convert';

// import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';

abstract class WhiteboardStore {
  Future<void> saveBoard(
    String boardId,
    List<Map<String, dynamic>> shapes, {
    List<Map<String, dynamic>>? notes,
    Map<String, double>? transform,
  });
  Future<Map<String, dynamic>?> loadBoard(String boardId);
}

//saving whiteboards and sticky notes to firebase
class FirestoreStore implements WhiteboardStore {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  @override
  Future<void> saveBoard(
    String boardId,
    List<Map<String, dynamic>> shapes, {
    List<Map<String, dynamic>>? notes,
    Map<String, double>? transform,
  }) async {
    final boardData = {
      'shapes': shapes,
      if (notes != null) 'notes': notes,
      if (transform != null) 'transform': transform,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _db
        .collection('boards')
        .doc(boardId)
        .set(boardData, SetOptions(merge: true));
  }

  //loading boards (includes sticky notes)
  @override
  Future<Map<String, dynamic>?> loadBoard(String boardId) async {
    final doc = await _db.collection('boards').doc(boardId).get();

    if (!doc.exists) return null;
    final data = doc.data();
    if (data == null) return null;

    final shapes =
        (data['shapes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final notes = (data['notes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final transform = (data['transform'] as Map<String, dynamic>?)?.map(
      (k, v) => MapEntry(k, (v as num).toDouble()),
    );

    return {
      'shapes': shapes,
      'notes': notes,
      'transform': transform,
      'updatedAt': data['updatedAt'],
    };
  }
}

// class LocalPrefsStore implements WhiteboardStore {
//   static String _key(String boardId) => 'wb.$boardId.v1';

//   @override
//   Future<void> saveBoard(
//     String boardId,
//     List<Map<String, dynamic>> shapes, {
//     List<Map<String, dynamic>>? notes,
//     List<double>? transform,
//   }) async {
//     final prefs = await SharedPreferences.getInstance();
//     final boardData = {
//       'shapes': shapes,
//       if (notes != null) 'notes': notes,
//       if (transform != null) 'transform': transform,
//       'updatedAt': DateTime.now().toIso8601String(),
//     };
//     await prefs.setString(_key(boardId), jsonEncode(boardData));
//   }

//   @override
//   Future<Map<String, dynamic>?> loadBoard(String boardId) async {
//     final prefs = await SharedPreferences.getInstance();
//     final raw = prefs.getString(_key(boardId));
//     if (raw == null || raw.isEmpty) return null;
//     return jsonDecode(raw) as Map<String, dynamic>;
//   }
// }

class ApiStore implements WhiteboardStore {
  final String baseUrl;
  final String? authToken;

  ApiStore({required this.baseUrl, this.authToken});

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (authToken != null) 'Authorization': 'Bearer $authToken',
  };

  @override
  Future<void> saveBoard(
    String boardId,
    List<Map<String, dynamic>> shapes, {
    List<Map<String, dynamic>>? notes,
    Map<String, double>? transform,
  }) async {
    final uri = Uri.parse('$baseUrl/boards/$boardId');
    final body = jsonEncode({
      'shapes': shapes,
      if (notes != null) 'notes': notes,
      if (transform != null) 'transform': transform,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });

    final res = await http.put(uri, headers: _headers, body: body);
    if (res.statusCode >= 400) {
      throw Exception('API save failed: ${res.statusCode} ${res.body}');
    }
  }

  @override
  Future<Map<String, dynamic>?> loadBoard(String boardId) async {
    final uri = Uri.parse('$baseUrl/boards/$boardId');
    final res = await http.get(uri, headers: _headers);

    if (res.statusCode == 404) return null;
    if (res.statusCode >= 400) {
      throw Exception('API load failed: ${res.statusCode} ${res.body}');
    }

    final data = jsonDecode(res.body);
    if (data is! Map<String, dynamic>) return null;

    final shapes =
        (data['shapes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final notes = (data['notes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final transform = (data['transform'] as List?)?.cast<num>();

    return {
      'shapes': shapes,
      'notes': notes,
      'transform': transform,
      'updatedAt': data['updatedAt'],
    };
  }
}
