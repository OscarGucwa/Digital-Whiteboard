import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

//saving whiteboards and sticky notes to firebase
class FirestoreStore{
  final FirebaseFirestore db;

  FirestoreStore({FirebaseFirestore? firestoreInstance})
      : db = firestoreInstance ?? FirebaseFirestore.instance;
  
  DocumentReference<Map<String, dynamic>> boardDoc(String boardId) {
    return db.collection('boards').doc(boardId);
  }
  
  Stream<Map<String, dynamic>?> boardStream(String boardId) {
    return boardDoc(boardId).snapshots().map((snap) {
      if (!snap.exists) {return null;}

      final data = snap.data();
      if (data == null) {return null;}

      final shapes = (data['shapes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final notes = (data['notes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      final transform = (data['transform'] as Map<String, dynamic>?)?.map((k, v) => MapEntry(k, (v as num).toDouble()),);
      return {
        'shapes': shapes,
        'notes': notes,
        'transform': transform,
        'updatedAt': data['updatedAt'],
      };
    });
  }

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

    await db
        .collection('boards')
        .doc(boardId)
        .set(boardData, SetOptions(merge: true));
  }

  //loading boards (includes sticky notes)
  Future<Map<String, dynamic>?> loadBoard(String boardId) async {
    final doc = await boardDoc(boardId).get();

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
