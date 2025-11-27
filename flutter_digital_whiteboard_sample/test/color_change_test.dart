import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/src/drawing_controller.dart';

void main() {
  test('Color Turns Blue from Red', () {
    // 1. Arrange

    final DrawingController _drawingController = DrawingController();
    final SimpleLine _line1 = SimpleLine();
    final SimpleLine _line2 = SimpleLine();
    double colorRed = 0.956862745098;
    double colorGreen = 0.262745098039;
    double colorBlue = 0.211764705882;


    // 2. Act

    _drawingController.setStyle(color: _drawingController.drawConfig.value.color.withValues(red: colorRed, green: colorGreen, blue: colorBlue));
    _line1.paint = _drawingController.drawConfig.value.paint;
    _line1.startDraw(const Offset(0, 0));
    _line1.drawing(const Offset(100, 100));
    _line1.toContentJson();
    _drawingController.addContent(_line1);

    colorRed = 0.329411764706;
    colorGreen = 0.262745098039;
    colorBlue = 1;
    _drawingController.setStyle(color: _drawingController.drawConfig.value.color.withValues(red: colorRed, green: colorGreen, blue: colorBlue));
    _line2.paint = _drawingController.drawConfig.value.paint;
    _line2.startDraw(const Offset(0, 0));
    _line2.drawing(const Offset(100, 100));
    _line2.toContentJson();
    _drawingController.addContent(_line2);


    // 3. Assert
    // Red = 0.329411764706;
    // Green = 0.262745098039;
    // Blue = 1;

    final list = _drawingController.getJsonList();
    final list0 = Map.fromEntries(list[0].entries);
    final list1 = Map.fromEntries(list[1].entries);
    expect(list.isEmpty, false);
    expect(Map.fromEntries(list0["paint"].entries)["color"] == 4294198070, true);
    expect(Map.fromEntries(list1["paint"].entries)["color"] == 4283712511, true);
  });
}