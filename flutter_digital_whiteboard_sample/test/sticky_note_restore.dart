import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_digital_whiteboard/sticky_note.dart';

void main() {
  test('StickyNote toMap / fromMap round trip works', () {
    final original = StickyNote(
      id: 1,
      position: const Offset(50, 100),
      size: const Size(200, 150),
      color: Colors.amber,
      text: 'Hello!',
      selected: false,
    );

    final map = original.toMap();

    final restored = StickyNoteJson.fromMap(map);

    expect(restored.id, original.id);
    expect(restored.position, original.position);
    expect(restored.size, original.size);
    expect(restored.text, original.text);
    expect(restored.selected, original.selected);

    expect(restored.color.value, original.color.value);
  });
}
