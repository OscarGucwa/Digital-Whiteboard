//The example file we used is published here:
//https://pub.dev/packages/flutter_drawing_board/example by fluttercandies.com

<<<<<<< HEAD
//Our project uses the example as a foundation/starting point

=======
import 'dart:async';
import 'dart:convert';
>>>>>>> origin/feature/KAN-16-ux-data-design-design
import 'dart:io';

// Flutter SDK imports
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Flutter drawing board imports
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_drawing_board/paint_extension.dart';
import 'selection_content.dart';

//Firebase setup
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'my_home_page.dart';
=======
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase before running app
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.dumpErrorToConsole(details);
    if (kReleaseMode) {
      exit(1);
    }
  };

  runApp(const MyApp());
}

// void main() {
//   FlutterError.onError = (FlutterErrorDetails details) {
//     FlutterError.dumpErrorToConsole(details);
//     if (kReleaseMode) {
//       exit(1);
//     }
//   };

//   runApp(const MyApp());
// }

//void main() {
//  FlutterError.onError = (FlutterErrorDetails details) {
//    FlutterError.dumpErrorToConsole(details);
//    if (kReleaseMode) {
//      exit(1);
//    }
//  };
//
//  runApp(const MyApp());
//}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Drawing Test',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const MyHomePage(),
    );
  }
}
<<<<<<< HEAD
=======

// Main screen widget
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

// State class for board screen
class _MyHomePageState extends State<MyHomePage> {
  // Store strategy (local now, API later)
  late final WhiteboardStore _store;
final String _boardId = 'default'; // Storage key
Timer? _saveDebounce; // Debounce timer

  /// 绘制控制器
  final DrawingController _drawingController = DrawingController(); // Comtroller for strokes

  final TransformationController _transformationController =
      TransformationController(); // Pan/Zoom

  double _colorOpacity = 1; // Current opacity slider

  // Debounced auto save whenever board changes
  void _scheduleSave() {
  _saveDebounce?.cancel();
  _saveDebounce = Timer(const Duration(milliseconds: 400), _persistBoard);
}

// Persist board to save
Future<void> _persistBoard() async {
  try {
    final list = _drawingController.getJsonList();
    await _store.saveBoard(_boardId, list);
  } catch (e) {
    debugPrint('Persist failed: $e');
  }
}

// Restoring the board from JSON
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

// Converting JSON back to PaintContent objects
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
      final ui.Image img = await _getImage(url);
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
  _store = LocalPrefsStore(); // use ApiStore(...) later for Mongo
  _drawingController.addListener(_scheduleSave);
  _restoreBoard(); // Load exisiting content on startup
}


  @override
  void dispose() {
    _saveDebounce?.cancel();
  _drawingController.removeListener(_scheduleSave);
  _persistBoard(); // Save the final state
    _drawingController.dispose();
    super.dispose();
  }

  // Export image from canvas
  Future<void> _getImageData() async {
    final Uint8List? data =
        (await _drawingController.getImageData())?.buffer.asUint8List();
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
                onTap: () => Navigator.pop(c), child: Image.memory(data)),
          );
        },
      );
    }
  }

  // Export current board as JSON and show in dialog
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
                constraints:
                    const BoxConstraints(maxWidth: 500, maxHeight: 800),
                padding: const EdgeInsets.all(20.0),
                child: SelectableText(
                  const JsonEncoder.withIndent('  ')
                      .convert(_drawingController.getJsonList()),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// 添加Json测试内容
  /// test line generation that requires 'test_data.dart' to be defined
  // void _addTestLine() {
  //   _drawingController.addContent(StraightLine.fromJson(_testLine1));
  //   _drawingController
  //       .addContents(<PaintContent>[StraightLine.fromJson(_testLine2)]);
  //   _drawingController.addContent(SimpleLine.fromJson(tData[0]));
  //   _drawingController.addContent(Eraser.fromJson(tData[1]));
  // }

  // Reset pan/zoom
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
              color: value.withValues(alpha: _colorOpacity)),
          itemBuilder: (_) {
            return <PopupMenuEntry<ui.Color>>[
              // Opacity slider
              PopupMenuItem<Color>(
                child: StatefulBuilder(
                  builder: (BuildContext context,
                      Function(void Function()) setState) {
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
              ), // Predefined accent colors
              ...Colors.accents.map((ui.Color color) {
                return PopupMenuItem<ui.Color>(
                    value: color,
                    child: Container(width: 100, height: 50, color: color));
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
              icon: const Icon(Icons.javascript_outlined), onPressed: _getJson),
          IconButton(icon: const Icon(Icons.check), onPressed: _getImageData),
          IconButton(
              icon: const Icon(Icons.restore_page_rounded),
              onPressed: _restBoard),
        ],
      ),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          systemNavigationBarColor: Colors.grey,
        ),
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
                            return DrawingBoard.defaultTools(t, _drawingController)
                              ..insert(
                                1,
                                DefToolItem(
                                  icon: Icons.change_history_rounded,
                                  isActive: t == Triangle,
                                  onTap: () => _drawingController.setPaintContent(Triangle()),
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
                                      builder: (BuildContext c) => const Center(child: CircularProgressIndicator()),
                                    );
                                    try {
                                      _drawingController.setPaintContent(
                                        ImageContent(await _getImage(_imageUrl), imageUrl: _imageUrl),
                                      );
                                    } finally {
                                      if (context.mounted) Navigator.pop(context);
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
                              )
                              ..insert(
                                4,
                                DefToolItem(
                                  icon: Icons.select_all,
                                  isActive: t == SelectionContent,
                                  onTap: () =>
                                    _drawingController.setPaintContent(SelectionContent()),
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
                                final boardRect = Rect.fromLTWH(n.position.dx,n.position.dy,n.size.width,n.size.height);
                                return MatrixUtils.transformRect(_transformationController.value, boardRect);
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
                                  child: _StickyNoteWidget(
                                    key: ValueKey('note-${note.id}'),
                                    note: note,
                                    minSize: const Size(_noteMinW, _noteMinH),
                                    scale: _currentScale,
                                    onTap: () {
                                      setState(() {
                                        for (final n in _notes) {n.selected = false;}
                                        note.selected = true;
                                      });
                                      _bringNoteToFront(i);
                                    },
                                    onDragBoardDelta: (delta) {
                                      //only this note re-renders
                                      setState(() {
                                        final newX = (note.position.dx + delta.dx)
                                            .clamp(0.0, boardWidth - note.size.width);
                                        final newY = (note.position.dy + delta.dy)
                                            .clamp(0.0, boardHeight - note.size.height);
                                        note.position = Offset(newX, newY);
                                      });
                                    },
                                    onResizeBoardDelta: (delta) {
                                      setState(() {
                                        final newW = (note.size.width + delta.dx)
                                            .clamp(_noteMinW, boardWidth - note.position.dx);
                                        final newH = (note.size.height + delta.dy)
                                            .clamp(_noteMinH, boardHeight - note.position.dy);
                                        note.size = Size(newW, newH);
                                      });
                                    },
                                    onColorChanged: (c) => setState(() => note.color = c),
                                    onDelete: () => setState(() => _notes.removeAt(i)),
                                    onTextChanged: (t) => setState(() => note.text = t),
                                  ),
                                ),
                              );
                            }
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

  double get _currentScale{
    //InteractiveViewer uses uniform scale, m[0] is enough
    final m = _transformationController.value.storage;
    final s = m[0];
    return (s == 0)? 1.0 : s;
  }

  int _nextNoteId = 0;

  void _addStickyNote() {
    setState(() {
      for (final n in _notes) {n.selected=false;}
      _notes.add(
        StickyNote(
          id: _nextNoteId++,
          position: const Offset(60,60), //board coords
          size: const Size(220,160),
          color: Colors.amber.shade200,
          text: 'New note',
          selected: true,
        ),
      );
    });
  }
  void _bringNoteToFront(int index) {
    setState((){
      final n = _notes.removeAt(index);
      _notes.add(n);
    });
  }
}