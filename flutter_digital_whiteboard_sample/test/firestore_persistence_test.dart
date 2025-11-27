import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import '../lib/store.dart';

void main() {
  test('FirestoreStore saves and loads board data correctly', () async {
    final fakeDb = FakeFirebaseFirestore();
    final store = FirestoreStore(firestoreInstance: fakeDb);

    const boardId = 'testing';

    final shapes = [
      {
        'type': 'SimpleLine',
        'points': [
          {'x': 0, 'y': 0},
          {'x': 10, 'y': 10},
        ],
      },
    ];

    final notes = [
      {
        'id': 1,
        'text': 'Hi',
        'position': {'dx': 20.0, 'dy': 30.0},
        'size': {'w': 100.0, 'h': 50.0},
        'color': 0xFFFFEE00,
        'selected': false,
      },
    ];

    final transform = {'zoom': 1.25, 'panX': 100.0, 'panY': 50.0};

    await store.saveBoard(boardId, shapes, notes: notes, transform: transform);

    final loaded = await store.loadBoard(boardId);

    expect(loaded, isNotNull);
    expect(loaded!['shapes'], shapes);
    expect(loaded['notes'], notes);

    expect(loaded['transform']['zoom'], 1.25);
    expect(loaded['transform']['panX'], 100.0);
    expect(loaded['transform']['panY'], 50.0);
    expect(loaded['updatedAt'], isNotNull);
  });
}
