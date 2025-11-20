import 'package:file_picker/file_picker.dart';
import 'dart:typed_data';

class FileService {
  static Future<PickedFileData?> pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg', 'pdf'],
      withData: true, // important for Flutter Web
    );

    if (result == null) return null;

    return PickedFileData(
      bytes: result.files.single.bytes!,
      name: result.files.single.name,
    );
  }
}

class PickedFileData {
  final Uint8List bytes;
  final String name;

  PickedFileData({required this.bytes, required this.name});
}
