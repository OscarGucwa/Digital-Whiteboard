import 'dart:async'; // Timer
import 'dart:convert'; // JsonEncode/Decode
import 'dart:ui' as ui; // low-level drawing types
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // System UI overlays
import 'package:flutter_digital_whiteboard/board_id_resolver.dart';
import 'package:flutter_digital_whiteboard/highlight.dart';
import 'package:flutter_drawing_board/flutter_drawing_board.dart';
import 'package:flutter_drawing_board/paint_contents.dart';
import 'package:flutter_drawing_board/paint_extension.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'store.dart'; // Firestore backed WhiteboardStore file
import 'triangle.dart'; // Custom triangle draw class
import 'box_node.dart';
import 'arrow_line.dart';
import 'ellipse_node.dart';
import 'image_content.dart'; // Custom image paint content wrapper
import 'utils/image_utils.dart'; // getImage url + ui.Image loader
import 'sticky_note.dart'; // Sticky notes widget + model
import 'login_screen.dart'; // for initial login screen
import 'movable_textbox.dart';
import 'firestore_connection_status.dart';

import 'services/pdf_exporter.dart';
import 'services/web_download.dart';
import 'services/web_download_stub.dart';

import 'test_data.dart'; //required to put predefined "test lines" on the white board

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Login UI',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const LoginScreen(),
    );
  }
}

  //helper class for the textboxes
  class _TextBox {
  _TextBox({
    required this.id,
    required this.position,
    required this.text,
    this.size = const Size(200, 60)
  });

  final int id;
  Offset position;
  String text;
  Size size;
}

// Stateful widget that is the whiteboard screen
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState(); // MyHomePage is created
}

/// This class manages the full lifecycle and state of the whiteboard screen,
/// including drawing operations, sticky notes, persistence, and viewport transforms.
class _MyHomePageState extends State<MyHomePage> {
  // persistance backend for storing strokes
  late final FirestoreStore _store;

  final BoardIdResolver _boardIdResolver = BoardIdResolver();

  late final FirestoreConnectionStatus connectionStatus;

  StreamSubscription<Map<String, dynamic>?>? _streamSub;
  Map<String, dynamic>? _boardJson;

  late final String _boardId;

  // Debounce timer for save bursts
  Timer? _saveDebounce;

  // controller from flutter_drawing_board import
  final DrawingController _drawingController = DrawingController();

  int? _selectedTextBoxId;

  static const IconData highlighterIcon = IconData(0xf364, fontFamily: 'MaterialSymbolsOutlined');

  // Handels 4x4 pan/zoom
  final TransformationController _transformationController =
      TransformationController();    

  // Current values assigned to color
  double _colorOpacity = 1;
  double _colorRed = 1;
  double _colorGreen = 0.3215686;
  double _colorBlue = 0.3215686;
  double _oldOpacity = 1;
  double _oldRed = 1;
  double _oldGreen = 0.3215686;
  double _oldBlue = 0.3215686;
  Color _oldColor1 = Colors.black;
  Color _oldColor2 = Colors.black;
  Color _oldColor3 = Colors.black;

  // List to keep track of undos
  List<Map<String, dynamic>> _undone = List.empty();

  //for exporting to pdf
  Future<void> _exportToPdf() async {
  // Capture the whiteboard image
  Uint8List? data =
      (await _drawingController.getImageData())?.buffer.asUint8List();

  if (data == null) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Failed to capture whiteboard.')),
    );
    return;
  }

  // Export using the service
  await PdfExporter.exportWhiteboardPdf(pngBytes: data);

  if (!mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('PDF exported successfully!')),
  );
}


  // generate SharedPreference key for stickynotes
  static String _notesKey(String boardId) => 'wb.$boardId.notes.v1';

  /// Restores sticky notes from local persistent storage (SharedPreferences).
  ///
  /// Decodes the saved JSON string into `StickyNote` objects and updates
  /// the `_notes` list while preserving z-order and selection state.
  /// Also ensures `_nextNoteId` continues from the highest restored ID + 1.
  ///
  /// If no notes are saved, or if decoding fails, nothing is restored.
  Future<void> _restoreNotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_notesKey(_boardId));
      if (raw == null || raw.isEmpty) return;

      final decoded = jsonDecode(raw);
      if (decoded is! List) return; // safety check

      final data = decoded.cast<Map<String, dynamic>>();
      final restored = data.map(StickyNoteJson.fromMap).toList();

      setState(() {
        _notes
          ..clear()
          ..addAll(restored);
        if (_notes.isNotEmpty) {
          _nextNoteId =
              (_notes.map((n) => n.id).reduce((a, b) => a > b ? a : b)) + 1;
        }
      });
    } catch (e) {
      debugPrint('Restore notes failed: $e');
    }
  }

  /// Schedules a debounced save of the current board state.
  ///
  /// Cancels any existing debounce timer and starts a new one with a
  /// 400ms delay. When the timer fires, `_persistBoard()` is called to
  /// save strokes, sticky notes, and transform data.
  ///
  Future<void>? _savePending;

  /// Prevents excessive writes when frequent edits occur.
  void _scheduleSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 400), () {
      _savePending = _persistBoard();
    });
  }

  // ---------- Board: persist & restore (strokes + notes + transform) --------

  /// Persists the entire whiteboard state (strokes, notes, and transform).
  ///
  /// - Retrieves the current drawing contents from [_drawingController] as JSON.
  /// - Saves the JSON list to the backend store using [_store].
  /// - Persists sticky notes locally via [_persistNotes].
  /// - Persists the viewport transform via [_persistTransform].
  ///
  /// Any errors during persistence are caught and logged.
  Future<void> _persistBoard() async {
    try {
      // Extract current list of strokes/shapes as JSON objects
      final list = _drawingController.getJsonList();
      _undone.clear();
      for (int v = list.length - 1; v >= _drawingController.currentIndex; v--) {
        _undone.insert(0, list[v]);
        list.removeAt(v);
      }
      final notes = _notes.map((n) => n.toMap()).toList();
      final zoom = _currentScale;
      final pan = _currentPan;
      final transform = {'zoom': zoom, 'panX': pan.dx, 'panY': pan.dy};

      // Save the list to the backend
      await _store.saveBoard(
        _boardId,
        list,
        notes: notes,
        transform: transform,
      );

      // // Persist viewpoint
      // await _persistTransform();
    } catch (e) {
      // Log any error
      debugPrint('Persist failed: $e');
    }
  }

  /// Restores the whiteboard’s drawing contents from persistent storage.
  ///
  /// - Loads a list of saved JSON items from [_store].
  /// - Reconstructs each [PaintContent] using [_contentFromJson].
  /// - Clears the current board and repopulates it with restored contents.
  /// - Calls [setState] to trigger a rebuild if contents were restored.

  Future<void> _restoreBoard() async {
    try {
      _streamSub = _store.boardStream(_boardId).listen((json) {
        setState(() {
          _boardJson = json;
        });
      });
      if (_boardJson == null) return;

      final items = (_boardJson!['shapes'] as List?)?.cast<Map<String, dynamic>>();
      if (items != null && items.isNotEmpty) {
        final contents = <PaintContent>[];
        for (final m in items) {
          final c = await _contentFromJson(m);
          if (c != null) contents.add(c);
        }
        _drawingController
          ..clear()
          ..addContents(contents);
      }
      final notesData = (_boardJson!['notes'] as List?)?.cast<Map<String, dynamic>>();
      if (notesData != null && notesData.isNotEmpty) {
        setState(() {
          _notes
            ..clear()
            ..addAll(notesData.map(StickyNoteJson.fromMap));
          _nextNoteId = _notes.isEmpty
              ? 0
              : _notes.map((n) => n.id).reduce((a, b) => a > b ? a : b) + 1;
        });
      }

      final transformData = _boardJson!['transform'];
      if (transformData is Map) {
        final zoom = (transformData['zoom'] ?? 1.0).toDouble();
        final panX = (transformData['panX'] ?? 0.0).toDouble();
        final panY = (transformData['panY'] ?? 0.0).toDouble();
        final mat = Matrix4.identity()
          ..translate(panX, panY)
          ..scale(zoom);
        setState(() => _transformationController.value = mat);
      } else {
        await _restoreTransform();
      }
      setState(() {});
    } catch (e) {
      debugPrint('Restore failed: $e');
    }
  }

  /// Reconstructs a [PaintContent] object from a JSON map.
  ///
  /// - Reads the `type` field to determine which content type to build.
  /// - Supports built-in shapes (line, rectangle, circle, eraser, etc.)
  ///   and custom types like [Triangle] and [ImageContent].
  /// - For [ImageContent], loads the image asynchronously via [getImage].
  ///
  /// Returns the reconstructed [PaintContent], or `null` if the type
  /// is unknown or invalid.
  Future<PaintContent?> _contentFromJson(Map<String, dynamic> data) async {
    // Get the "type" field to identify which PaintContent to rebuild
    final String? type = data['type'] as String?;
    if (type == null) return null;

    switch (type) {
      // Built-in shapes and tools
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

      // Custom shape
      case 'Triangle':
        return Triangle.fromJson(data);
      case 'BoxNode':
        return BoxNode.fromJson(data);
      case 'EllipseNode':
        return EllipseNode.fromJson(data);
      case 'ArrowLine':
        return ArrowLine.fromJson(data);

      // Custom image content
      case 'ImageContent':

        // Extract the image URL; return null if missing
        final String url = (data['imageUrl'] as String?) ?? '';
        if (url.isEmpty) return null;

        // Load the image from the URL into a ui.Image object
        final ui.Image img = await getImage(url);

        // Reconstruct an ImageContent using stored position, size, paint style, and image
        return ImageContent.data(
          startPoint: jsonToOffset(data['startPoint'] as Map<String, dynamic>),
          size: jsonToOffset(data['size'] as Map<String, dynamic>),
          image: img,
          imageUrl: url,
          paint: jsonToPaint(data['paint'] as Map<String, dynamic>),
        );

      // If type is unknown, return null
      default:
        return null;
    }
  }
//for the textboxes
  final List<_TextBox> _textBoxes = [];

  int _nextTextBoxId = 0;

  void _addTextBox() {
    setState(() {
      _textBoxes.add(_TextBox(
        id: _nextTextBoxId++,
        position: const Offset(100, 100),
        text: 'New text',
      ));
    });
  }




  /// Initializes state when the widget is first created.
  ///
  /// - Instantiates the backend store ([FirestoreStore]).
  /// - Registers a listener on [_drawingController] to trigger
  ///   debounced saves on any change.
  /// - Restores previously saved board contents, sticky notes,
  ///   and viewport transform to continue from the last session.
  @override
  void initState() {
    super.initState();

    // Initialize the Firestore-backed board store
    _store = FirestoreStore();

    // Attach a listener so that any stroke changes trigger a debounced save
    _drawingController.addListener(_scheduleSave);

    // resolve the board id
    _boardId = _boardIdResolver.resolveBoardId();
    
    // get status of firestore connection
    connectionStatus = FirestoreConnectionStatus(
      () => _store.boardDoc(_boardId).snapshots(),
    );
    connectionStatus.start();

    _startBoardStream();

    // Restore previously saved state: board contents, notes, and viewport
    //_restoreBoard();
    //_restoreNotes();
    //_restoreTransform();
  }

  /// Cleans up resources when the widget is removed from the tree.
  ///
  /// - Cancels any pending debounce timers.
  /// - Removes listeners from [_drawingController].
  /// - Performs a final best-effort save of the board and notes.
  /// - Disposes the [_drawingController] to free resources.
  /// - Calls [super.dispose] to complete teardown.
  @override
  void dispose() async {
    // Cancel any pending debounce save timer
    _saveDebounce?.cancel();

    // Remove the stroke change listener
    _drawingController.removeListener(_scheduleSave);

    if (_savePending != null) {
      try {
        await _savePending;
      } catch (e) {
        debugPrint('Final save failed: $e');
      }
    } else {
      // No pending save? Perform a last save
      await _persistBoard();
    }

    // Dispose of the drawing controller to free resources
    _drawingController.dispose();

    connectionStatus.dispose();

    // Unsubscribe from board updates
    _streamSub?.cancel();

    // Teardown
    super.dispose();
  }

  _startBoardStream() {
    _streamSub = _store.boardStream(_boardId).listen((json) async {
      if (!mounted) return;

      if (json == null) {
        debugPrint('boardStream: no content for board $_boardId yet');
        return;
      }

      try {
        await _restoreBoardFromJson(json);
      } catch (e, st) {
        debugPrint('Restore failed: $e\n$st');
      }

    });
  }

  Future<void> _restoreBoardFromJson(Map<String, dynamic> json) async {
    _boardJson = json;

    // ----- shapes -----
    final items = (json['shapes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    if (items.isNotEmpty) {
      final contents = <PaintContent>[];
      for (final m in items) {
        final c = await _contentFromJson(m);
        if (c != null) contents.add(c);
      }
      for (int v = 0; v < _undone.length; v++) {
        final c = await _contentFromJson(_undone[v]);
        if (c != null) contents.add(c);
      }
      _drawingController
        ..clear()
        ..addContents(contents);
      for (int v = 0; v < _undone.length; v++) {
        _drawingController.undo();
      }
    } else {
      _drawingController.clear();
    }

    // ----- notes -----
    final notesData = (json['notes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    setState(() {
      _notes
        ..clear()
        ..addAll(notesData.map(StickyNoteJson.fromMap));
      _nextNoteId = _notes.isEmpty
          ? 0
          : _notes.map((n) => n.id).reduce((a, b) => a > b ? a : b) + 1;
    });

    // ----- transform -----
    final transformData = json['transform'];
    if (transformData is Map) {
      final zoom = (transformData['zoom'] ?? 1.0).toDouble();
      final panX = (transformData['panX'] ?? 0.0).toDouble();
      final panY = (transformData['panY'] ?? 0.0).toDouble();
      final mat = Matrix4.identity()
        ..translate(panX, panY)
        ..scale(zoom);
      setState(() => _transformationController.value = mat);
    } else {
      await _restoreTransform();
    }
}

  // ----- Utilities: export image, view JSON, reset transform -----

  /// Captures the current drawing board as an image and displays it in a dialog.
  ///
  /// - Uses [_drawingController.getImageData] to render the canvas to raw
  ///   image bytes ([Uint8List]).
  /// - If the capture fails, logs an error message and returns.
  /// - If successful and the widget is still mounted, shows the image
  ///   in a full-screen dialog. The dialog can be dismissed by tapping.
  Future<void> _getImageData() async {
    // Render the current board contents to image data (Uint8List)
    final Uint8List? data = (await _drawingController.getImageData())?.buffer
        .asUint8List();

    // If no image data was produced, log an error and return
    if (data == null) {
      debugPrint('Failed to get image data');
      return;
    }

    // If the widget is still mounted in the tree, show the image in a dialog
    if (mounted) {
      showDialog<void>(
        context: context,
        builder: (BuildContext c) {
          return Material(
            color:
                Colors.transparent, // Background of the dialog is see-through
            child: InkWell(
              onTap: () => Navigator.pop(c), // Close dialog when tapped
              child: Image.memory(data), // Display the captured image
            ),
          );
        },
      );
    }
  }

  /// Displays the current drawing board’s contents as formatted JSON.
  ///
  /// - Retrieves the board contents from [_drawingController.getJsonList].
  /// - Prints the JSON with indentation.
  /// - Shows the JSON inside a modal dialog with scrollable, selectable text.
  /// - Dialog closes when tapped.
  Future<void> _getJson() async {
    // Open a dialog to display the JSON
    showDialog<void>(
      context: context,
      builder: (BuildContext c) {
        return Center(
          child: Material(
            color: Colors.white, // White background for readability
            child: InkWell(
              onTap: () => Navigator.pop(c), // Close when tapped anywhere
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: 500, // Limit dialog width
                  maxHeight: 800, // Limit dialog height
                ),
                padding: const EdgeInsets.all(20.0),

                // Print the JSON with two-space indentation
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

  /// Adds predefined test strokes to the drawing board for debugging purposes.
  ///
  /// - Requires `test_data.dart` to provide sample JSON definitions (e.g., `testLine1`, `testLine2`).
  /// - Prints the current board JSON to the debug console.
  /// - Adds sample strokes (straight line, simple line, eraser) to the board
  ///   using their JSON definitions.
  ///
  /// *Note:* This method is commented out by default since it depends
  /// on external test data.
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

  /// Resets the whiteboard viewport transformation back to default.
  ///
  /// - Sets the [_transformationController] matrix to [Matrix4.identity],
  ///   effectively removing any zooming, panning, or rotation.
  /// - Useful for resetting the canvas view to its original state.
  void _restBoard() {
    // Reset the transformation matrix to identity
    _transformationController.value = Matrix4.identity();
  }

  // ------------------------------- UI ---------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.grey,
      appBar: AppBar(
        leading: null,
        title: MenuBar(
          children: [PopupMenuButton<Color>(
              icon: const Icon(Icons.menu),
              onOpened: ()
              {
                _oldOpacity = _drawingController.getColor.a;
                _oldRed = _drawingController.getColor.r;
                _oldGreen = _drawingController.getColor.g;
                _oldBlue = _drawingController.getColor.b;
              },
              onCanceled: ()
              {
                _oldColor3 = _oldColor2;
                _oldColor2 = _oldColor1;
                _oldColor1 = Colors.black.withValues(alpha: _oldOpacity, red: _oldRed, green: _oldGreen, blue: _oldBlue);
              },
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
                  PopupMenuItem<Color>(
                    child: StatefulBuilder(
                      builder: (BuildContext context,
                          Function(void Function()) setState) {
                        return Slider(
                          value: _colorRed,
                          activeColor: Colors.redAccent,
                          onChanged: (double v) {
                            setState(() => _colorRed = v);
                            _drawingController.setStyle(
                              color: _drawingController.drawConfig.value.color
                                  .withValues(red: _colorRed),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  PopupMenuItem<Color>(
                    child: StatefulBuilder(
                      builder: (BuildContext context,
                          Function(void Function()) setState) {
                        return Slider(
                          value: _colorGreen,
                          activeColor: Colors.greenAccent,
                          onChanged: (double v) {
                            setState(() => _colorGreen = v);
                            _drawingController.setStyle(
                              color: _drawingController.drawConfig.value.color
                                  .withValues(green: _colorGreen),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  PopupMenuItem<Color>(
                    child: StatefulBuilder(
                      builder: (BuildContext context,
                          Function(void Function()) setState) {
                        return Slider(
                          value: _colorBlue,
                          activeColor: Colors.blueAccent,
                          onChanged: (double v) {
                            setState(() => _colorBlue = v);
                            _drawingController.setStyle(
                              color: _drawingController.drawConfig.value.color
                                  .withValues(blue: _colorBlue),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  /* ...Colors.accents.map((ui.Color color) {
                    return PopupMenuItem<ui.Color>(
                      value: color,
                      child: Container(width: 100, height: 50, color: color),
                    ); 
                  }),*/
                ];
              },
            ),
            PopupMenuButton<Color>(
              icon: const Icon(Icons.color_lens),
              onSelected: (ui.Color value)
              {
                _oldColor3 = _oldColor2;
                _oldColor2 = _oldColor1;
                _oldColor1 = _drawingController.getColor;
                _drawingController.setStyle(
                  color: value.withValues(alpha: _colorOpacity),
                );
                _colorRed = value.r;
                _colorGreen = value.g;
                _colorBlue = value.b;
              },
              itemBuilder: (_) {
                return <PopupMenuEntry<ui.Color>>[
                  PopupMenuItem<ui.Color>(
                    value: _oldColor1,
                    child: Container(width: 100, height: 50, color: _oldColor1),
                  ),
                  PopupMenuItem<ui.Color>(
                    value: _oldColor2,
                    child: Container(width: 100, height: 50, color: _oldColor2),
                  ),
                  PopupMenuItem<ui.Color>(
                    value: _oldColor3,
                    child: Container(width: 100, height: 50, color: _oldColor3),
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
        Text('Drawing Test', style: TextStyle(fontSize: 20))]
        ),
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
                              )
                              ..insert(
                                4,
                                DefToolItem(
                                  icon: Icons.stop_rounded,
                                  isActive: t == BoxNode,
                                  onTap: () => _drawingController
                                      .setPaintContent(BoxNode(id: Uuid().v4())),
                                ),
                              )
                              ..insert(
                                5,
                                DefToolItem(
                                  icon: Icons.arrow_forward,
                                  isActive: t == ArrowLine,
                                  onTap: () => _drawingController
                                      .setPaintContent(ArrowLine(id: Uuid().v4())),
                                ),
                              )
                              ..insert(
                                6,
                                DefToolItem(
                                  icon: Icons.vignette,
                                  isActive: t == EllipseNode,
                                  onTap: () => _drawingController
                                      .setPaintContent(EllipseNode(id: Uuid().v4())),
                                ),
                              

                              )..insert(
                                  7,
                                  DefToolItem(
                                    icon: Icons.text_fields,
                                    isActive: false,
                                    onTap: _addTextBox,
                                  ),
                                )..insert(
                                  8,
                                  DefToolItem(
                                    icon: Icons.picture_as_pdf,
                                    isActive:false,
                                    onTap:_exportToPdf,

                                    
                                    )
                                )
                              ..insert(
                                9,
                                DefToolItem(
                                  icon: highlighterIcon,
                                  isActive: t == Highlight,
                                  onTap: () {
                                    _drawingController.setPaintContent(Highlight());
                                  }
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
                        // Text boxes overlay
                        ...List.generate(_textBoxes.length, (i) {
                          final box = _textBoxes[i];

                          return MovableTextBox(
                            key: ValueKey('textbox-${box.id}'),
                            text: box.text,
                            position: box.position,
                            size: box.size,
                            scale: _currentScale,
                            isSelected: box.id == _selectedTextBoxId,

                            onTap:(){
                              setState((){
                                _selectedTextBoxId = box.id;
                              });
                            },
                            onChanged: (val) {
                              setState(() => box.text = val);
                              _scheduleSave();
                            },
                            onPositionChanged: (delta) {
                              setState(() => box.position += delta);
                              _scheduleSave();
                            },

                            onDelete: () {
                              setState((){
                                _textBoxes.removeAt(i);
                               // _textBoxes.removeWhere((t) => t.id == box.id);
                                 if (_selectedTextBoxId == box.id) _selectedTextBoxId = null;
                                });
                                _scheduleSave();
                            },  

                            onResize: (newSize){
                              setState(() {
                                _textBoxes[i].size = newSize;
                                
                              });
                              _scheduleSave();
                            }
                          );
                        }),

                        StreamBuilder<RealTimeConnectionStatus>(
                          stream: connectionStatus.statusStream,
                          builder: (context, snapshot) {
                            final status = snapshot.data ?? RealTimeConnectionStatus.connecting;

                            return Text(
                              {
                                RealTimeConnectionStatus.connecting: 'Connecting...',
                                RealTimeConnectionStatus.connected: 'Connected',
                                RealTimeConnectionStatus.disconnected: 'Disconnected',
                                RealTimeConnectionStatus.reconnecting: 'Reconnecting...',
                              }[status]!,
                              style: TextStyle(
                                color: status == RealTimeConnectionStatus.connected
                                  ? Colors.green
                                  : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                        ),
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

  // ---------------- Sticky note state & helpers ----------------

  // List of all sticky notes currently placed on the whiteboard.
  // Each note contains position, size, color, text, and selection state.
  final List<StickyNote> _notes = [];

  // Minimum allowed width and height for any sticky note.
  // Prevents notes from being resized too small to interact with.
  static const double _noteMinW = 120;
  static const double _noteMinH = 90;

  /// Gets the current zoom scale of the whiteboard.
  ///
  /// - Reads the [Matrix4] transformation from [_transformationController].
  /// - Since [InteractiveViewer] uses uniform scaling, the x-scale (m[0]) is enough.
  /// - Returns `1.0` if the scale matrix is invalid or zero.
  double get _currentScale {
    // Access the 4x4 matrix representing the current transformation
    final m = _transformationController.value.storage;

    // Extract the horizontal scaling factor (uniform for both x and y)
    final s = m[0];

    // If invalid (0), fall back to 1.0 (no scaling)
    return (s == 0) ? 1.0 : s;
  }

  Offset get _currentPan {
    final m = _transformationController.value.storage;
    // Translation terms are m[12] (x) and m[13] (y)
    return Offset(m[12], m[13]);
  }

  // Counter for generating unique IDs for new sticky notes.
  int _nextNoteId = 0;

  /// Creates and adds a new sticky note to the whiteboard.
  ///
  /// - Deselects all existing notes.
  /// - Creates a new [StickyNote] with:
  ///   - Unique ID (from [_nextNoteId]).
  ///   - Default position at (60, 60) board coordinates.
  ///   - Default size of 220×160 pixels.
  ///   - Default color (amber).
  ///   - Default text label "New note".
  ///   - Marked as selected.
  /// - Adds the note to [_notes] and triggers a UI rebuild.
  /// - Calls [_scheduleSave] to persist the new state.
  void _addStickyNote() {
    setState(() {
      // Deselect all existing notes
      for (final n in _notes) {
        n.selected = false;
      }

      // Create a new note and add it to the list
      _notes.add(
        StickyNote(
          id: _nextNoteId++, // Assign unique ID
          position: const Offset(60, 60), // Default starting position
          size: const Size(220, 160), // Default size
          color: Colors.amber.shade200, // Default note color
          text: 'New note', // Default note text
          selected: true, // New note is auto-selected
        ),
      );
    });

    // Schedule persistence of the updated notes
    _scheduleSave();
  }

  /// Brings a sticky note to the front of the z-order (topmost layer).
  ///
  /// - Removes the note at the given [index] from [_notes].
  /// - Re-inserts it at the end of the list, which is rendered last.
  /// - Triggers a UI rebuild to reflect the new order.
  /// - Calls [_scheduleSave] to persist the updated state.
  void _bringNoteToFront(int index) {
    setState(() {
      // Remove the note at the given index
      final n = _notes.removeAt(index);

      // Add it back to the end of the list (topmost in rendering order)
      _notes.add(n);
    });

    // Schedule persistence of the updated notes/z-order
    _scheduleSave();
  }

  // ---------------- Transform (pan/zoom) persistence ----------------

  // Builds a unique key for saving/restoring the board's transform
  // (pan/zoom matrix) in [SharedPreferences].
  static String _xformKey(String boardId) => 'wb.$boardId.xform.v1';

  /// Persists the current whiteboard transform (pan/zoom state).
  ///
  /// - Retrieves the [Matrix4] transformation matrix from
  ///   [_transformationController].
  /// - Extracts its 16 storage values (list of doubles).
  /// - Encodes the list as JSON and stores it in [SharedPreferences]
  ///   under a board-specific key.
  /// - Errors are caught and ignored to avoid breaking the app flow.
  Future<void> _persistTransform() async {
    try {
      // Get the SharedPreferences instance for local key-value storage
      final prefs = await SharedPreferences.getInstance();

      // Extract the current 4x4 transform matrix values as a flat list
      final m = _transformationController.value.storage;

      // Save the serialized matrix (JSON string) under the board-specific key
      await prefs.setString(_xformKey(_boardId), jsonEncode(m));
    } catch (_) {}
    // Ignore errors silently — failure to persist is non-critical
  }

  /// Persists the current whiteboard transform (pan/zoom state).
  ///
  /// - Retrieves the [Matrix4] transformation matrix from
  ///   [_transformationController].
  /// - Extracts its 16 storage values (list of doubles).
  /// - Encodes the list as JSON and stores it in [SharedPreferences]
  ///   under a board-specific key.
  /// - Errors are caught and ignored to avoid breaking the app flow.
  Future<void> _restoreTransform() async {
    try {
      // Get the SharedPreferences instance for local storage
      final prefs = await SharedPreferences.getInstance();

      // Load the saved transform JSON string (if any)
      final raw = prefs.getString(_xformKey(_boardId));

      if (raw == null || raw.isEmpty) return;

      // Decode the string into a dynamic list (expected 16 doubles)
      final List<dynamic> vals = jsonDecode(raw);

      // Convert dynamic list to doubles and rebuild the Matrix4
      final Matrix4 mat = Matrix4.fromList(vals.cast<double>());

      // Update the transformation controller and refresh UI
      setState(() => _transformationController.value = mat);
    } catch (_) {}
    // Ignore errors silently — failure to restore is non-critical
  }
}
