import 'dart:typed_data';

/// Defines how files are saved, loaded, and deleted.
/// Implementations can store files locally or in the cloud.
abstract class FileStorage {
  Future<String> saveFile(Uint8List bytes, String name, String mime);
  Future<Uint8List?> loadFile(String id);
  Future<void> deleteFile(String id);
}
