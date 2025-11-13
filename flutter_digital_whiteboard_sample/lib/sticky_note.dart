import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import 'color_dot.dart';

class StickyNote {
  final int id;
  Offset position;
  Size size;
  Color color;
  String text;
  bool selected;
  StickyNote({
    required this.id,
    required this.position,
    required this.size,
    required this.color,
    required this.text,
    this.selected = false,
  });
}

Map<String, dynamic> offsetToMap(Offset o) => {'dx': o.dx, 'dy': o.dy};
Offset offsetFromMap(Map<String, dynamic> m) =>
    Offset((m['dx'] as num).toDouble(), (m['dy'] as num).toDouble());

Map<String, dynamic> sizeToMap(Size s) => {'w': s.width, 'h': s.height};
Size sizeFromMap(Map<String, dynamic> m) =>
    Size((m['w'] as num).toDouble(), (m['h'] as num).toDouble());

int colorToInt(Color c) => c.toARGB32(); // ARGB int
Color colorFromInt(int v) => Color(v);

extension StickyNoteJson on StickyNote {
  Map<String, dynamic> toMap() => {
    'id': id,
    'position': offsetToMap(position),
    'size': sizeToMap(size),
    'color': colorToInt(color),
    'text': text,
    'selected': selected,
  };

  static StickyNote fromMap(Map<String, dynamic> m) => StickyNote(
    id: m['id'] as int,
    position: offsetFromMap(m['position'] as Map<String, dynamic>),
    size: sizeFromMap(m['size'] as Map<String, dynamic>),
    color: colorFromInt(m['color'] as int),
    text: (m['text'] as String?) ?? '',
    selected: (m['selected'] as bool?) ?? false,
  );
}

class StickyNoteWidget extends StatefulWidget {
  final StickyNote note;
  final Size minSize;
  final double scale;
  final VoidCallback onTap;
  final ValueChanged<Offset> onDragBoardDelta;
  final ValueChanged<Offset> onResizeBoardDelta;
  final ValueChanged<Color> onColorChanged;
  final VoidCallback onDelete;
  final ValueChanged<String> onTextChanged;

  const StickyNoteWidget({
    super.key,
    required this.note,
    required this.minSize,
    required this.scale,
    required this.onTap,
    required this.onDragBoardDelta,
    required this.onResizeBoardDelta,
    required this.onColorChanged,
    required this.onDelete,
    required this.onTextChanged,
  });

  @override
  State<StickyNoteWidget> createState() => _StickyNoteWidgetState();
}

class _StickyNoteWidgetState extends State<StickyNoteWidget> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  final List<Color> _palette = [
    Colors.amberAccent,
    Colors.lightGreenAccent,
    Colors.lightBlueAccent,
    Colors.pinkAccent,
    Colors.limeAccent,
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.note.text);
  }

  @override
  void didUpdateWidget(covariant StickyNoteWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note.text != widget.note.text &&
        _controller.text != widget.note.text) {
      _controller.text = widget.note.text;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  BoxDecoration _boxDecoration(bool selected, Color color) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: selected ? Colors.black.withValues(alpha: 0.6) : Colors.black26,
        width: selected ? 1.5 : 1.0,
      ),
      boxShadow: [
        BoxShadow(
          blurRadius: selected ? 10 : 6,
          spreadRadius: selected ? 1 : 0.5,
          offset: const Offset(1, 2),
          color: Colors.black.withValues(alpha: 0.15),
        ),
      ],
    );
  }

  Widget _renderLaTeXOrPlain(String text) {
    // If wrapped in $...$, treat as LaTeX
    final inline = RegExp(r'^\$(.*)\$$', dotAll: true);

    if (inline.hasMatch(text.trim())) {
      final latex = inline.firstMatch(text.trim())!.group(1)!;
      return SingleChildScrollView(
        child: SelectableRegion(
          focusNode: FocusNode(),
          selectionControls: materialTextSelectionControls,
          child: Math.tex(latex, textStyle: const TextStyle(fontSize: 18)),
        ),
      );
    }

    // No LaTeX — return normal text
    return SelectableText(
      text,
      style: const TextStyle(
        fontSize: 16,
        height: 1.25,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note;

    return Listener(
      onPointerDown: (_) => widget.onTap(),
      child: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: widget.minSize.width,
            minHeight: widget.minSize.height,
          ),
          child: Container(
            decoration: _boxDecoration(note.selected, note.color),
            child: Column(
              children: [
                //Title bar - drag here
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapDown: (_) => widget.onTap(),
                  onPanUpdate: (d) {
                    //screen delta -> board delta
                    widget.onDragBoardDelta(
                      Offset(
                        d.delta.dx / widget.scale,
                        d.delta.dy / widget.scale,
                      ),
                    );
                  },
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.drag_indicator, size: 16),
                        const SizedBox(width: 6),
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: _palette
                                  .map(
                                    (c) => ColorDot(
                                      color: c,
                                      selected:
                                          c.toARGB32() == note.color.toARGB32(),
                                      onTap: () => widget.onColorChanged(c),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: widget.onDelete,
                        ),
                      ],
                    ),
                  ),
                ),
                // Text area
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Focus(
                      onFocusChange: (hasFocus) {
                        setState(() {}); // Rebuild to switch mode
                      },
                      child: _focusNode.hasFocus
                          // EDIT MODE
                          ? TextField(
                              focusNode: _focusNode,
                              controller: _controller,
                              maxLines: null,
                              decoration: const InputDecoration(
                                isCollapsed: true,
                                border: InputBorder.none,
                              ),
                              style: const TextStyle(
                                fontSize: 16,
                                height: 1.25,
                                fontWeight: FontWeight.w500,
                              ),
                              onChanged: widget.onTextChanged,
                            )
                          // VIEW MODE (RENDER LATEX IF POSSIBLE)
                          : _renderLaTeXOrPlain(widget.note.text),
                    ),
                  ),
                ),
                //Resize handle - bottom-right
                Align(
                  alignment: Alignment.bottomRight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (d) {
                      widget.onResizeBoardDelta(
                        Offset(
                          d.delta.dx / widget.scale,
                          d.delta.dy / widget.scale,
                        ),
                      );
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(6.0),
                      child: Icon(Icons.open_in_full, size: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
