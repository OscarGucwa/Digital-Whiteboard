import 'package:flutter/material.dart';
import 'latex_text.dart';

/// Simple text box that can be dragged and edited inline.
class MovableTextBox extends StatefulWidget {
  const MovableTextBox({
    super.key,
    required this.text,
    required this.position,
    required this.size,
    required this.onChanged,
    required this.onPositionChanged,
    required this.onDelete,
    required this.onResize,
    this.onTap,
    this.scale = 1.0,
    this.isSelected = false,
  });

  final String text;
  final Offset position;
  final Size size;
  final void Function(String) onChanged;
  final void Function(Offset) onPositionChanged;
  final void Function() onDelete;
  final void Function(Size) onResize;
  final VoidCallback? onTap;
  final double scale;
  final bool isSelected;

  @override
  State<MovableTextBox> createState() => _MovableTextBoxState();
}

class _MovableTextBoxState extends State<MovableTextBox> {
  late TextEditingController _controller;
  bool _editing = false;
  Offset? _dragStart;
  late Size _size;
  bool _resizing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.text);
    _size = widget.size; // <-- required to make resize work
  }

  @override
  void didUpdateWidget(covariant MovableTextBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    // keep internal size in sync if parent updates it
    if (oldWidget.size != widget.size) _size = widget.size;
    if (oldWidget.text != widget.text && !_editing)
      _controller.text = widget.text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Offset _screenToBoardDelta(Offset delta) {
    return delta / widget.scale;
  }

  void _startResize(DragStartDetails d) {
    _resizing = true;
  }

  void _updateResize(DragUpdateDetails d) {
    setState(() {
      _size = Size(
        (_size.width + d.delta.dx / widget.scale).clamp(100, 600),
        (_size.height + d.delta.dy / widget.scale).clamp(40, 400),
      );
    });
    widget.onResize(_size);
  }

  void _endResize(DragEndDetails d) {
    _resizing = false;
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
          widget.onTap?.call();
          if (!_editing) setState(() => _editing = true);
        },
        onPanStart: (details) {
          if (_editing || _resizing) return;
          _dragStart = details.globalPosition;
        },
        onPanUpdate: (details) {
          if (_editing || _dragStart == null || _resizing) return;
          final delta = details.globalPosition - _dragStart!;
          _dragStart = details.globalPosition;
          widget.onPositionChanged(_screenToBoardDelta(delta));
        },
        onPanEnd: (_) => _dragStart = null,

        // 🔥 FIX: Stack goes inside child of GestureDetector
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // ---------------- TEXT CONTAINER ----------------
            Container(
              width: _size.width,
              height: _size.height,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.8),
                border: Border.all(
                  color: widget.isSelected ? Colors.blueAccent : Colors.grey,
                ),
              ),
              child: _editing
                  ? TextField(
                      controller: _controller,
                      autofocus: true,
                      maxLines: null,
                      style: TextStyle(fontSize: fontSize),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isCollapsed: true,
                      ),
                      onSubmitted: (val) {
                        setState(() => _editing = false);
                        widget.onChanged(val);
                      },
                    )
                  : LatexText(
                      widget.text,
                      style: TextStyle(fontSize: fontSize),
                    ),
            ),
            if (widget.isSelected)
              Positioned(
                right: -10,
                top: -10,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: widget.onDelete,
                  child: Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.red,
                    ),
                    padding: const EdgeInsets.all(3),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ),

            // ---------------- RESIZE HANDLE ----------------
            Positioned(
              right: 0,
              bottom: 0,
              child: GestureDetector(
                onPanStart: _startResize,
                onPanUpdate: _updateResize,
                onPanEnd: _endResize,
                child: const Icon(
                  Icons.open_in_full,
                  size: 16,
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
