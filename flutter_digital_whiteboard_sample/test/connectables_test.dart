import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_digital_whiteboard/connectable.dart';
import 'package:flutter_digital_whiteboard/box_node.dart'; // Using BoxNode to test the registry

void main() {
  group('Connectables Registry Logic', () {
    // 1. Setup: Define IDs for our test shapes
    const String box1Id = 'box-1';
    const String box2Id = 'box-2';

    // We need to clean up the singleton before/after tests 
    // since it persists in memory
    setUp(() {
      // manually unregister known IDs to ensure a clean slate.
      Connectables.I.unregister(box1Id);
      Connectables.I.unregister(box2Id);
    });

    test('nearestAnchor finds the closest shape correctly', () {
      // 2. Arrange: Create two boxes far apart
      
      // Box 1: Top-Left corner (0,0) to (100,100)
      final box1 = BoxNode(id: box1Id);
      box1.startDraw(const Offset(0, 0));
      box1.drawing(const Offset(100, 100)); // Sets endPoint

      // Box 2: Further down (300,300) to (400,400)
      final box2 = BoxNode(id: box2Id);
      box2.startDraw(const Offset(300, 300));
      box2.drawing(const Offset(400, 400));

      // 3. Act: Probe a point that is definitely closer to Box 1
      // Point (110, 50) is very close to Box 1's right edge
      final hit = Connectables.I.nearestAnchor(const Offset(110, 50));

      // 4. Assert
      expect(hit, isNotNull, reason: 'Should have found a connection point');
      expect(hit!.id, equals(box1Id), reason: 'Should have snapped to Box 1');
      
      // Box 1's Right Anchor is at (100, 50). 
      // Distance from probe (110, 50) to anchor (100, 50) should be 10.0
      expect(hit.distance, equals(10.0));
    });

    test('nearestAnchor ignores excluded IDs (prevent self-snapping)', () {
      // 2. Arrange: Register Box 1
      final box1 = BoxNode(id: box1Id);
      box1.startDraw(const Offset(0, 0));
      box1.drawing(const Offset(100, 100));

      // 3. Act: Ask for nearest anchor to Box 1's center, 
      // BUT exclude Box 1 (simulating an arrow starting from Box 1)
      final hit = Connectables.I.nearestAnchor(
        const Offset(50, 50), 
        excludeId: box1Id
      );

      // 4. Assert
      expect(hit, isNull, reason: 'Should return null because the only shape nearby was excluded');
    });
  });
}