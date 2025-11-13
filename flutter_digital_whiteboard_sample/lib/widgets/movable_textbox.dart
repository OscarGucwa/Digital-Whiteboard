import 'package:flutter/material.dart';

/// Simple text box that can be dragged and edited inline.
class MovableTextBox extends StatefulWidget {
  const MovableTextBox({
    super.key,
    required this.text,
    required this.position,
    required this.onChanged,
    required this.onPositionChanged,
    this.scale = 1.0,
    this.isSelected = false,
  });

  final String text;
  final Offset position;
  final void Function(String) onChanged;
  final void Function(Offset) onPositionChanged;
  final double scale;
  final bool isSelected;

  @override
  State<MovableTextBox> createState() => _MovableTextBoxState();
}

class _MovableTextBoxState extends State<MovableTextBox> {
  late TextEditingController _controller;
  bool _editing = false;
  Offset? _dragStart;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Offset _screenToBoardDelta(Offset delta) {
    return delta / widget.scale;
  }

  @override
  Widget build(BuildContext context) {
    final fontSize = 16.0 * (1 / widget.scale).clamp(0.5, 2.5);

    return Positioned(
      left: widget.position.dx,
      top: widget.position.dy,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!_editing) {
            setState(() => _editing = true);
          }
        },
        onPanStart: (details) {
          if (_editing) return;
          _dragStart = details.globalPosition;
        },
        onPanUpdate: (details) {
          if (_editing || _dragStart == null) return;
          final delta = details.globalPosition - _dragStart!;
          _dragStart = details.globalPosition;
          widget.onPositionChanged(_screenToBoardDelta(delta));
        },
        onPanEnd: (_) => _dragStart = null,
        child: Container(
          width: 200,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.8),
            border: Border.all(
              color: widget.isSelected ? Colors.blueAccent : Colors.grey,
            ),
          ),
          padding: const EdgeInsets.all(4),
          child: _editing
              ? TextField(
                  controller: _controller,
                  autofocus: true,
                  style: TextStyle(fontSize: fontSize),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onSubmitted: (val) {
                    setState(() => _editing = false);
                    widget.onChanged(val);
                  },
                )
              : Text(
                  widget.text,
                  style: TextStyle(fontSize: fontSize),
                ),
        ),
      ),
    );
  }
}
