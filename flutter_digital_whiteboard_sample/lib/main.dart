//This example file is published here: 
//https://pub.dev/packages/flutter_drawing_board/example by fluttercandies.com

//The project is based on the example

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_drawing_board/paint_extension.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

//import 'test_data.dart'; //required to put predefined "test lines" on the white board

Future<ui.Image> _getImage(String path) async {
  final Completer<ImageInfo> completer = Completer<ImageInfo>();
  final NetworkImage img = NetworkImage(path);
  img.resolve(ImageConfiguration.empty).addListener(
    ImageStreamListener((ImageInfo info, _) {
      completer.complete(info);
    }),
  );

  final ImageInfo imageInfo = await completer.future;

  return imageInfo.image;
}

const Map<String, dynamic> _testLine1 = <String, dynamic>{
  'type': 'StraightLine',
  'startPoint': <String, dynamic>{
    'dx': 68.94337550070736,
    'dy': 62.05980083656557
  },
  'endPoint': <String, dynamic>{
    'dx': 277.1373386828114,
    'dy': 277.32029957032194
  },
  'paint': <String, dynamic>{
    'blendMode': 3,
    'color': 4294198070,
    'filterQuality': 3,
    'invertColors': false,
    'isAntiAlias': false,
    'strokeCap': 1,
    'strokeJoin': 1,
    'strokeWidth': 4.0,
    'style': 1
  }
};

const Map<String, dynamic> _testLine2 = <String, dynamic>{
  'type': 'StraightLine',
  'startPoint': <String, dynamic>{
    'dx': 106.35164817830423,
    'dy': 255.9575653134524
  },
  'endPoint': <String, dynamic>{
    'dx': 292.76034659254094,
    'dy': 92.125586665872
  },
  'paint': <String, dynamic>{
    'blendMode': 3,
    'color': 4294198070,
    'filterQuality': 3,
    'invertColors': false,
    'isAntiAlias': false,
    'strokeCap': 1,
    'strokeJoin': 1,
    'strokeWidth': 4.0,
    'style': 1
  }
};
/// ------------------------------------------------------------
/// Persistence Interface & Stores
/// ------------------------------------------------------------

abstract class WhiteboardStore {
  Future<void> saveBoard(String boardId, List<Map<String, dynamic>> json);
  Future<List<Map<String, dynamic>>?> loadBoard(String boardId);
}

class LocalPrefsStore implements WhiteboardStore {
  static String _key(String boardId) => 'wb.$boardId.v1';

  @override
  Future<void> saveBoard(String boardId, List<Map<String, dynamic>> json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(boardId), jsonEncode(json));
  }

  @override
  Future<List<Map<String, dynamic>>?> loadBoard(String boardId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(boardId));
    if (raw == null || raw.isEmpty) return null;
    final List data = jsonDecode(raw) as List;
    return data.cast<Map<String, dynamic>>();
  }
}

class ApiStore implements WhiteboardStore {
  final String baseUrl;
  final String? authToken;

  ApiStore({required this.baseUrl, this.authToken});

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

  @override
  Future<void> saveBoard(String boardId, List<Map<String, dynamic>> json) async {
    final uri = Uri.parse('$baseUrl/boards/$boardId');
    final body = jsonEncode({
      'items': json,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    final res = await http.put(uri, headers: _headers, body: body);
    if (res.statusCode >= 400) {
      throw Exception('API save failed: ${res.statusCode} ${res.body}');
    }
  }

  @override
  Future<List<Map<String, dynamic>>?> loadBoard(String boardId) async {
    final uri = Uri.parse('$baseUrl/boards/$boardId');
    final res = await http.get(uri, headers: _headers);
    if (res.statusCode == 404) return null;
    if (res.statusCode >= 400) {
      throw Exception('API load failed: ${res.statusCode} ${res.body}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final items = (data['items'] as List?)?.cast<Map<String, dynamic>>();
    return items;
  }
}



/// Custom drawn triangles
class Triangle extends PaintContent {
  Triangle();

  Triangle.data({
    required this.startPoint,
    required this.A,
    required this.B,
    required this.C,
    required Paint paint,
  }) : super.paint(paint);

  factory Triangle.fromJson(Map<String, dynamic> data) {
    return Triangle.data(
      startPoint: jsonToOffset(data['startPoint'] as Map<String, dynamic>),
      A: jsonToOffset(data['A'] as Map<String, dynamic>),
      B: jsonToOffset(data['B'] as Map<String, dynamic>),
      C: jsonToOffset(data['C'] as Map<String, dynamic>),
      paint: jsonToPaint(data['paint'] as Map<String, dynamic>),
    );
  }

  Offset startPoint = Offset.zero;

  Offset A = Offset.zero;
  Offset B = Offset.zero;
  Offset C = Offset.zero;

  @override
  String get contentType => 'Triangle';

  @override
  void startDraw(Offset startPoint) => this.startPoint = startPoint;

  @override
  void drawing(Offset nowPoint) {
    A = Offset(
        startPoint.dx + (nowPoint.dx - startPoint.dx) / 2, startPoint.dy);
    B = Offset(startPoint.dx, nowPoint.dy);
    C = nowPoint;
  }

  @override
  void draw(Canvas canvas, Size size, bool deeper) {
    final Path path = Path()
      ..moveTo(A.dx, A.dy)
      ..lineTo(B.dx, B.dy)
      ..lineTo(C.dx, C.dy)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  Triangle copy() => Triangle();

  @override
  Map<String, dynamic> toContentJson() {
    return <String, dynamic>{
      'startPoint': startPoint.toJson(),
      'A': A.toJson(),
      'B': B.toJson(),
      'C': C.toJson(),
      'paint': paint.toJson(),
    };
  }
}

/// Custom drawn image
/// url: https://web-strapi.mrmilu.com/uploads/flutter_logo_470e9f7491.png
const String _imageUrl =
    'https://web-strapi.mrmilu.com/uploads/flutter_logo_470e9f7491.png';

class ImageContent extends PaintContent {
  ImageContent(this.image, {this.imageUrl = ''});

  ImageContent.data({
    required this.startPoint,
    required this.size,
    required this.image,
    required this.imageUrl,
    required Paint paint,
  }) : super.paint(paint);

  factory ImageContent.fromJson(Map<String, dynamic> data) {
    return ImageContent.data(
      startPoint: jsonToOffset(data['startPoint'] as Map<String, dynamic>),
      size: jsonToOffset(data['size'] as Map<String, dynamic>),
      imageUrl: data['imageUrl'] as String,
      image: data['image'] as ui.Image,
      paint: jsonToPaint(data['paint'] as Map<String, dynamic>),
    );
  }

  Offset startPoint = Offset.zero;
  Offset size = Offset.zero;
  final String imageUrl;
  final ui.Image image;

  @override
  String get contentType => 'ImageContent';

  @override
  void startDraw(Offset startPoint) => this.startPoint = startPoint;

  @override
  void drawing(Offset nowPoint) => size = nowPoint - startPoint;

  @override
  void draw(Canvas canvas, Size size, bool deeper) {
    final Rect rect = Rect.fromPoints(startPoint, startPoint + this.size);
    paintImage(canvas: canvas, rect: rect, image: image, fit: BoxFit.fill);
  }

  @override
  ImageContent copy() => ImageContent(image);

  @override
  Map<String, dynamic> toContentJson() {
    return <String, dynamic>{
      'startPoint': startPoint.toJson(),
      'size': size.toJson(),
      'imageUrl': imageUrl,
      'paint': paint.toJson(),
    };
  }
}


class StickyNote{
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

int colorToInt(Color c) => c.value;        // ARGB int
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


class _ColorDot extends StatelessWidget{
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _ColorDot({
    required this.color, 
    required this.selected, 
    required this.onTap
  });
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? Colors.black87 : Colors.black26,
              width: selected ? 1.5 : 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _StickyNoteWidget extends StatefulWidget{
  final StickyNote note;
  final Size minSize;
  final double scale;
  final VoidCallback onTap;
  final ValueChanged<Offset> onDragBoardDelta;
  final ValueChanged<Offset> onResizeBoardDelta;
  final ValueChanged<Color> onColorChanged;
  final VoidCallback onDelete;
  final ValueChanged<String> onTextChanged;

  const _StickyNoteWidget({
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
  State<_StickyNoteWidget> createState() => _StickyNoteWidgetState();
}

class _StickyNoteWidgetState extends State<_StickyNoteWidget> {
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
  void didUpdateWidget(covariant _StickyNoteWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note.text != widget.note.text &&
      _controller.text != widget.note.text) {
        _controller.text = widget.note.text;
    }
  }

  @override
  void dispose(){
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
          offset: const Offset(1,2),
          color: Colors.black.withValues(alpha:0.15)
        )
      ],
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
                    widget.onDragBoardDelta(Offset(d.delta.dx / widget.scale, d.delta.dy/ widget.scale));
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
                                .map((c) => _ColorDot(
                                  color: c,
                                  selected: c.toARGB32() == note.color.toARGB32(),
                                  onTap: () => widget.onColorChanged(c),
                                ))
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
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: TextField(
                      focusNode: _focusNode,
                      controller: _controller,
                      maxLines: null,
                      decoration: const InputDecoration(
                        isCollapsed: true,
                        border: InputBorder.none,
                      ),
                      style: const TextStyle(fontSize: 16, height: 1.25, fontWeight: FontWeight.w500),
                      onChanged: widget.onTextChanged,
                      onTap: () {
                        widget.onTap();
                        _focusNode.requestFocus();
                      },
                    ),
                  ),
                ),
                //Resize handle - bottom-right
                Align(
                  alignment: Alignment.bottomRight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: (d) {
                      widget.onResizeBoardDelta(Offset(d.delta.dx/widget.scale, d.delta.dy/widget.scale));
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
        )
      ),
    );
  }
}
void main() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.dumpErrorToConsole(details);
    if (kReleaseMode) {
      exit(1);
    }
  };

  runApp(const MyApp());
}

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
    final restored = data.cast<Map<String, dynamic>>().map(StickyNoteJson.fromMap).toList();

    // maintain z-order & selection as saved
    setState(() {
      _notes
        ..clear()
        ..addAll(restored);
      // ensure _nextNoteId continues from max id + 1
      if (_notes.isNotEmpty) {
        _nextNoteId = (_notes.map((n) => n.id).reduce((a, b) => a > b ? a : b)) + 1;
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
              ),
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
                                      _scheduleSave();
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
                                      _scheduleSave();
                                    },
                                    onResizeBoardDelta: (delta) {
                                      setState(() {
                                        final newW = (note.size.width + delta.dx)
                                            .clamp(_noteMinW, boardWidth - note.position.dx);
                                        final newH = (note.size.height + delta.dy)
                                            .clamp(_noteMinH, boardHeight - note.position.dy);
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
    _scheduleSave();
  }
  void _bringNoteToFront(int index) {
    setState((){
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