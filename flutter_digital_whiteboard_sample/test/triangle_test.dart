import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_digital_whiteboard/triangle.dart'; 

void main() {
  test('Triangle calculates vertices correctly based on drag', () {
    // 1. Arrange
    final triangle = Triangle();
    final startPoint = const Offset(0, 0);
    final endPoint = const Offset(100, 100);

    // 2. Act
    triangle.startDraw(startPoint);
    triangle.drawing(endPoint); 

    // 3. Assert
    expect(triangle.A, const Offset(50, 0));
    expect(triangle.B, const Offset(0, 100));
    expect(triangle.C, const Offset(100, 100));
  });
}