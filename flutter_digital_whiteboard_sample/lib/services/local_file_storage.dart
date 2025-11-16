import 'dart:typed_data';
import 'file_storage.dart';

class LocalFileStorage implements FileStorage {
  final Map<String, Uint8List> _files = {};

  @override
  Future<String> saveFile(Uint8List bytes, String name, String mime) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    _files[id] = bytes;
    return id;
  }

  @override
  Future<Uint8List?> loadFile(String id) async => _files[id];

  @override
  Future<void> deleteFile(String id) async {
    _files.remove(id);
  }
}
