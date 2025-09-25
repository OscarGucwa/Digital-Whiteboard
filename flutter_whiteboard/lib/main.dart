import 'package:flutter/material.dart';
import 'dart:ui' as ui;

void main() => runApp(const WhiteboardApp());

// Root widget of the application.
class WhiteboardApp extends StatelessWidget {
  const WhiteboardApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false, // Hide the debug banner
      home: Whiteboard(), // Set Whiteboard as the home screen
    );
  }
}
// Stateful widget to manage drawing state.
class Whiteboard extends StatefulWidget {
  const Whiteboard({super.key});
  @override
  State<Whiteboard> createState() => _WhiteboardState();  // Create state for the widget
}
//  State class for Whiteboard widget.
class _WhiteboardState extends State<Whiteboard> {
  final List<List<Offset>> _strokes = []; // List to hold all strokes
  List<Offset>? _current;
 // Start a new stroke
  void _start(Offset p) {
    _current = [p];
    _strokes.add(_current!);
    setState(() {}); //   Trigger a rebuild
  }
// Update the current stroke with new point
  void _update(Offset p) {
    _current?.add(p);
    setState(() {});
  }
// End the current stroke
  void _end() {
    _current = null;
  }
// Build the UI
  @override
  Widget build(BuildContext context) {
    return Scaffold( // creates page layout
      body: LayoutBuilder( // provides the avaliable size for canvas constraint
        builder: (_, constraints) {
          return GestureDetector( // detects user mouse or touch input
            onPanStart: (d) => _start(d.localPosition),
            onPanUpdate: (d) => _update(d.localPosition),
            onPanEnd: (_) => _end(),
            child: CustomPaint( // widget for custom drawing
              size: Size(constraints.maxWidth, constraints.maxHeight), // set canvas size
              foregroundPainter: _BoardPainter(_strokes), // painter for strokes
              child: Container(color: Colors.white), // white background for the whiteboard
            ),
          );
        },
      ),
      backgroundColor: const Color(0xFFEEEEEE), // light grey background color
    );
  }
}
// Custom painter to draw the strokes on the canvas.
class _BoardPainter extends CustomPainter {
  _BoardPainter(this.strokes);
  final List<List<Offset>> strokes;
// Paint method to draw on the canvas
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Draw each stroke as a path by connecting the points
    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      final path = ui.Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }
 // Tells Flutter to repaint for every drag and click event
  @override
  bool shouldRepaint(covariant _BoardPainter oldDelegate) =>
      oldDelegate.strokes != strokes;
}