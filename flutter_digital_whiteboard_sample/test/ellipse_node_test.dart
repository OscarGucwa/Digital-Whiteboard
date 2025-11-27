import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_digital_whiteboard/ellipse_node.dart';

void main() {
  test('EllipseNode generates correct anchor points', () {
    // 1. Arrange
    // Create an ellipse from (0,0) to (100,100)
    final orb = EllipseNode(id: 'test-id');
    orb.startPoint = const Offset(0, 0);
    orb.endPoint = const Offset(100, 100);

    // 2. Act
    final anchors = orb.getAnchorPoints();

    // 3. Assert
    // We expect 4 anchors:
    // Left:   (0, 50)
    // Right:  (100, 50)
    // Top:    (50, 0)
    // Bottom: (50, 100)
    
    expect(anchors.length, 4);
    expect(anchors.contains(const Offset(0, 50)), isTrue);   // Left
    expect(anchors.contains(const Offset(100, 50)), isTrue); // Right
    expect(anchors.contains(const Offset(50, 0)), isTrue);   // Top
    expect(anchors.contains(const Offset(50, 100)), isTrue); // Bottom
  });
}