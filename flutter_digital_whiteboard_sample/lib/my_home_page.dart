import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_drawing_board/paint_extension.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store.dart';
import 'triangle.dart';
import 'image_content.dart';
import 'utils/image_utils.dart';
import 'sticky_note.dart';

import 'test_data.dart'; //required to put predefined "test lines" on the white board

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  late final WhiteboardStore _store;
  final String _boardId = 'default';
  Timer? _saveDebounce;

  /// 绘制控制器
  final DrawingController _drawingController = DrawingController();

  final TransformationController _transformationController =
      TransformationController();

  double _colorOpacity = 1;
  static String _notesKey(String boardId) => 'wb.$boardId.notes.v1';

  Future<void> _persistNotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = _notes.map((n) => n.toMap()).toList();
      await prefs.setString(_notesKey(_boardId), jsonEncode(payload));
    } catch (e) {
      debugPrint('Persist notes failed: $e');
    }
  }

  Future<void> _restoreNotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_notesKey(_boardId));
      if (raw == null || raw.isEmpty) return;
      final List data = jsonDecode(raw) as List;
      final restored = data
          .cast<Map<String, dynamic>>()
          .map(StickyNoteJson.fromMap)
          .toList();

      // maintain z-order & selection as saved
      setState(() {
        _notes
          ..clear()
          ..addAll(restored);
        // ensure _nextNoteId continues from max id + 1
        if (_notes.isNotEmpty) {
          _nextNoteId =
              (_notes.map((n) => n.id).reduce((a, b) => a > b ? a : b)) + 1;
        }
      });
    } catch (e) {
      debugPrint('Restore notes failed: $e');
    }
  }

  void _scheduleSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 400), _persistBoard);
  }

  Future<void> _persistBoard() async {
    try {
      final list = _drawingController.getJsonList();
      await _store.saveBoard(_boardId, list);
      await _persistNotes();
      await _persistTransform();
    } catch (e) {
      debugPrint('Persist failed: $e');
    }
  }

  Future<void> _restoreBoard() async {
    try {
      final items = await _store.loadBoard(_boardId);
      if (items == null) return;

      final contents = <PaintContent>[];
      for (final m in items) {
        final c = await _contentFromJson(m);
        if (c != null) contents.add(c);
      }
      if (contents.isNotEmpty && mounted) {
        _drawingController.clear();
        _drawingController.addContents(contents);
        setState(() {});
      }
    } catch (e) {
      debugPrint('Restore failed: $e');
    }
  }

  Future<PaintContent?> _contentFromJson(Map<String, dynamic> data) async {
    final String? type = data['type'] as String?;
    if (type == null) return null;

    switch (type) {
      case 'SimpleLine':
        return SimpleLine.fromJson(data);
      case 'StraightLine':
        return StraightLine.fromJson(data);
      case 'Eraser':
        return Eraser.fromJson(data);
      case 'SmoothLine':
        return SmoothLine.fromJson(data);
      case 'Rectangle':
        return Rectangle.fromJson(data);
      case 'Circle':
        return Circle.fromJson(data);

      case 'Triangle':
        return Triangle.fromJson(data);

      case 'ImageContent':
        final String url = (data['imageUrl'] as String?) ?? '';
        if (url.isEmpty) return null;
        final ui.Image img = await getImage(url);
        return ImageContent.data(
          startPoint: jsonToOffset(data['startPoint'] as Map<String, dynamic>),
          size: jsonToOffset(data['size'] as Map<String, dynamic>),
          image: img,
          imageUrl: url,
          paint: jsonToPaint(data['paint'] as Map<String, dynamic>),
        );

      default:
        return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _store = FirestoreStore(); // Firebase DB
    _drawingController.addListener(_scheduleSave);
    _restoreBoard();
    _restoreNotes();
    _restoreTransform();
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    _drawingController.removeListener(_scheduleSave);
    _persistBoard();
    _persistNotes();
    _drawingController.dispose();
    super.dispose();
  }

  /// 获取画板数据 `getImageData()`
  Future<void> _getImageData() async {
    final Uint8List? data = (await _drawingController.getImageData())?.buffer
        .asUint8List();
    if (data == null) {
      debugPrint('获取图片数据失败');
      return;
    }

    if (mounted) {
      showDialog<void>(
        context: context,
        builder: (BuildContext c) {
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.pop(c),
              child: Image.memory(data),
            ),
          );
        },
      );
    }
  }

  /// 获取画板内容 Json `getJsonList()`
  Future<void> _getJson() async {
    showDialog<void>(
      context: context,
      builder: (BuildContext c) {
        return Center(
          child: Material(
            color: Colors.white,
            child: InkWell(
              onTap: () => Navigator.pop(c),
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: 500,
                  maxHeight: 800,
                ),
                padding: const EdgeInsets.all(20.0),
                child: SelectableText(
                  const JsonEncoder.withIndent(
                    '  ',
                  ).convert(_drawingController.getJsonList()),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // 添加Json测试内容
  // test line generation that requires 'test_data.dart' to be defined
  // void _addTestLine() {

  //   final json = _drawingController.getJsonList();
  //   debugPrint(const JsonEncoder.withIndent('  ').convert(json));

  //   _drawingController.addContent(StraightLine.fromJson(testLine1));
  //   _drawingController
  //       .addContents(<PaintContent>[StraightLine.fromJson(testLine2)]);
  //   _drawingController.addContent(SimpleLine.fromJson(testLine1));
  //   _drawingController.addContent(Eraser.fromJson(testLine2));
  // }

  void _restBoard() {
    _transformationController.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.grey,
      appBar: AppBar(
        leading: PopupMenuButton<Color>(
          icon: const Icon(Icons.color_lens),
          onSelected: (ui.Color value) => _drawingController.setStyle(
            color: value.withValues(alpha: _colorOpacity),
          ),
          itemBuilder: (_) {
            return <PopupMenuEntry<ui.Color>>[
              PopupMenuItem<Color>(
                child: StatefulBuilder(
                  builder:
                      (
                        BuildContext context,
                        Function(void Function()) setState,
                      ) {
                        return Slider(
                          value: _colorOpacity,
                          onChanged: (double v) {
                            setState(() => _colorOpacity = v);
                            _drawingController.setStyle(
                              color: _drawingController.drawConfig.value.color
                                  .withValues(alpha: _colorOpacity),
                            );
                          },
                        );
                      },
                ),
              ),
              ...Colors.accents.map((ui.Color color) {
                return PopupMenuItem<ui.Color>(
                  value: color,
                  child: Container(width: 100, height: 50, color: color),
                );
              }),
            ];
          },
        ),
        title: const Text('Drawing Test'),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        actions: <Widget>[
          //IconButton(
          //icon: const Icon(Icons.line_axis), onPressed: _addTestLine), //test line button does not work without 'test_data.dart'
          IconButton(
            icon: const Icon(Icons.javascript_outlined),
            onPressed: _getJson,
          ),
          IconButton(icon: const Icon(Icons.check), onPressed: _getImageData),
          IconButton(
            icon: const Icon(Icons.restore_page_rounded),
            onPressed: _restBoard,
          ),
        ],
      ),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(systemNavigationBarColor: Colors.grey),
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    return Stack(
                      children: [
                        // Drawing board stays at the bottom
                        DrawingBoard(
                          transformationController: _transformationController,
                          controller: _drawingController,
                          background: Container(
                            width: constraints.maxWidth,
                            height: constraints.maxHeight,
                            color: Colors.white,
                          ),
                          showDefaultActions: true,
                          showDefaultTools: true,
                          defaultToolsBuilder: (Type t, _) {
                            return DrawingBoard.defaultTools(
                                t,
                                _drawingController,
                              )
                              ..insert(
                                1,
                                DefToolItem(
                                  icon: Icons.change_history_rounded,
                                  isActive: t == Triangle,
                                  onTap: () => _drawingController
                                      .setPaintContent(Triangle()),
                                ),
                              )
                              ..insert(
                                2,
                                DefToolItem(
                                  icon: Icons.image_rounded,
                                  isActive: t == ImageContent,
                                  onTap: () async {
                                    showDialog(
                                      context: context,
                                      barrierDismissible: false,
                                      builder: (BuildContext c) => const Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                    try {
                                      _drawingController.setPaintContent(
                                        ImageContent(
                                          await getImage(
                                            ImageContent.getImageURL(),
                                          ),
                                          imageUrl: ImageContent.getImageURL(),
                                        ),
                                      );
                                    } finally {
                                      if (context.mounted) {
                                        Navigator.pop(context);
                                      }
                                    }
                                  },
                                ),
                              )
                              ..insert(
                                3,
                                DefToolItem(
                                  icon: Icons.note_add,
                                  isActive: t == StickyNote,
                                  onTap: () {
                                    _addStickyNote();
                                  },
                                ),
                              );
                          },
                        ),

                        // Sticky notes overlay — only captures events where a note exists.
                        ...List.generate(_notes.length, (i) {
                          final note = _notes[i];

                          return StatefulBuilder(
                            key: ValueKey('note-host-${note.id}'),
                            builder: (context, localSetState) {
                              Rect toScreenRect(StickyNote n) {
                                final boardRect = Rect.fromLTWH(
                                  n.position.dx,
                                  n.position.dy,
                                  n.size.width,
                                  n.size.height,
                                );
                                return MatrixUtils.transformRect(
                                  _transformationController.value,
                                  boardRect,
                                );
                              }

                              final r = toScreenRect(note); // screen-space rect

                              double boardWidth = constraints.maxWidth;
                              double boardHeight = constraints.maxHeight;

                              return Positioned(
                                left: r.left,
                                top: r.top,
                                width: r.width,
                                height: r.height,
                                child: RepaintBoundary(
                                  child: StickyNoteWidget(
                                    key: ValueKey('note-${note.id}'),
                                    note: note,
                                    minSize: const Size(_noteMinW, _noteMinH),
                                    scale: _currentScale,
                                    onTap: () {
                                      setState(() {
                                        for (final n in _notes) {
                                          n.selected = false;
                                        }
                                        note.selected = true;
                                      });
                                      _bringNoteToFront(i);
                                      _scheduleSave();
                                    },
                                    onDragBoardDelta: (delta) {
                                      //only this note re-renders
                                      setState(() {
                                        final newX =
                                            (note.position.dx + delta.dx).clamp(
                                              0.0,
                                              boardWidth - note.size.width,
                                            );
                                        final newY =
                                            (note.position.dy + delta.dy).clamp(
                                              0.0,
                                              boardHeight - note.size.height,
                                            );
                                        note.position = Offset(newX, newY);
                                      });
                                      _scheduleSave();
                                    },
                                    onResizeBoardDelta: (delta) {
                                      setState(() {
                                        final newW =
                                            (note.size.width + delta.dx).clamp(
                                              _noteMinW,
                                              boardWidth - note.position.dx,
                                            );
                                        final newH =
                                            (note.size.height + delta.dy).clamp(
                                              _noteMinH,
                                              boardHeight - note.position.dy,
                                            );
                                        note.size = Size(newW, newH);
                                      });
                                      _scheduleSave();
                                    },
                                    onColorChanged: (c) {
                                      setState(() => note.color = c);
                                      _scheduleSave();
                                    },
                                    onDelete: () {
                                      setState(() => _notes.removeAt(i));
                                      _scheduleSave();
                                    },
                                    onTextChanged: (t) {
                                      setState(() => note.text = t);
                                      _scheduleSave();
                                    },
                                  ),
                                ),
                              );
                            },
                          );
                        }),
                      ],
                    );
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: SelectableText(
                  'https://github.com/fluttercandies/flutter_drawing_board',
                  style: TextStyle(fontSize: 10, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  final List<StickyNote> _notes = [];
  static const double _noteMinW = 120;
  static const double _noteMinH = 90;

  double get _currentScale {
    //InteractiveViewer uses uniform scale, m[0] is enough
    final m = _transformationController.value.storage;
    final s = m[0];
    return (s == 0) ? 1.0 : s;
  }

  int _nextNoteId = 0;

  void _addStickyNote() {
    setState(() {
      for (final n in _notes) {
        n.selected = false;
      }
      _notes.add(
        StickyNote(
          id: _nextNoteId++,
          position: const Offset(60, 60), //board coords
          size: const Size(220, 160),
          color: Colors.amber.shade200,
          text: 'New note',
          selected: true,
        ),
      );
    });
    _scheduleSave();
  }

  void _bringNoteToFront(int index) {
    setState(() {
      final n = _notes.removeAt(index);
      _notes.add(n);
    });
    _scheduleSave();
  }

  static String _xformKey(String boardId) => 'wb.$boardId.xform.v1';

  Future<void> _persistTransform() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final m = _transformationController.value.storage; // List<double> (16)
      await prefs.setString(_xformKey(_boardId), jsonEncode(m));
    } catch (_) {}
  }

  Future<void> _restoreTransform() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_xformKey(_boardId));
      if (raw == null || raw.isEmpty) return;
      final List<dynamic> vals = jsonDecode(raw);
      final Matrix4 mat = Matrix4.fromList(vals.cast<double>());
      setState(() => _transformationController.value = mat);
    } catch (_) {}
  }
}
