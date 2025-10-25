import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class UploadedFile {
  final String id;
  final String name;
  final String mime;
  final Uint8List bytes;
  final ui.Image? image;
  Offset position;
  Size size;
  bool selected;

  UploadedFile({
    required this.id,
    required this.name,
    required this.mime,
    required this.bytes,
    this.image,
    required this.position,
    required this.size,
    this.selected = false,
  });
}
