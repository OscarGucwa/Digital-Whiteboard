//This file is only included on Flutter web builds.
// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:html' as html;

void downloadBytesWeb(List<int> bytes, String filename) {
  final blob = html.Blob([bytes], 'application/pdf');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..setAttribute("download", filename)
    ..click();

  html.Url.revokeObjectUrl(url);
}
