//This example file is published here: 
//https://pub.dev/packages/flutter_drawing_board/example by fluttercandies.com

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

// Flutter SDK imports
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Flutter drawing board imports
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_drawing_board/paint_extension.dart';

// Persistence libraries
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;  // REST calls for future API's

//import 'test_data.dart'; //required to put predefined "test lines" on the white board

// Helper: load an image from a network URL asynchronously and return a ui.Image
Future<ui.Image> _getImage(String path) async {
  final Completer<ImageInfo> completer = Completer<ImageInfo>();
  final NetworkImage img = NetworkImage(path);

  // Resolve the image
  img.resolve(ImageConfiguration.empty).addListener(
    ImageStreamListener((ImageInfo info, _) {
      completer.complete(info);
    }),
  );

  final ImageInfo imageInfo = await completer.future;

  return imageInfo.image;
}

// example JSON for a line (testing purpose)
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

// (testing purpose)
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
// ------------------------------------------------------------
// Persistence Interface & Stores
// ------------------------------------------------------------
// Defines interface for saving/loading a board
abstract class WhiteboardStore {
  Future<void> saveBoard(String boardId, List<Map<String, dynamic>> json);
  Future<List<Map<String, dynamic>>?> loadBoard(String boardId);
}
// Implementation using shared preferences for local storage (currently) / local storage on the web (future)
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

// remote persistance with REST API
class ApiStore implements WhiteboardStore {
  final String baseUrl; // API base URL
  final String? authToken; // bearer token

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

// Custom drawn triangles
class Triangle extends PaintContent {
  Triangle();

  Triangle.data({
    required this.startPoint,
    required this.A,
    required this.B,
    required this.C,
    required Paint paint,
  }) : super.paint(paint);

  // Factory to recreate triangle from JSON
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
  
  // Serialize to JSON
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

  // Recreating image from JSON (requires ui.image object)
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

// entry point
void main() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.dumpErrorToConsole(details);
    if (kReleaseMode) {
      exit(1);
    }
  };

  runApp(const MyApp());
}
// root widget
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
                    return DrawingBoard(
                      // boardPanEnabled: false,
                      // boardScaleEnabled: false,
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
                                  builder: (BuildContext c) {
                                    return const Center(
                                      child: CircularProgressIndicator(),
                                    );
                                  },
                                );

                                try {
                                  _drawingController
                                      .setPaintContent(ImageContent(
                                    await _getImage(_imageUrl),
                                    imageUrl: _imageUrl,
                                  ));
                                } catch (e) {
                                  //
                                } finally {
                                  if (context.mounted) {
                                    Navigator.pop(context);
                                  }
                                }
                              },
                            ),
                          );
                      },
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
}