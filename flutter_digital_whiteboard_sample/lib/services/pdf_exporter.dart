import 'dart:typed_data';
import 'dart:html' as html;
import 'package:pdf/widgets.dart' as pw;

class PdfExporter {
  static Future<void> exportWhiteboardPdf({
    required Uint8List pngBytes,
    String filename = 'whiteboard.pdf',
  }) async {

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Image(
              pw.MemoryImage(pngBytes),
            ),
          );
        },
      ),
    );

    final pdfBytes = await pdf.save();

    _downloadBytesWeb(pdfBytes, filename);
  }

  // ------------------------------
  // Web download helper
  // ------------------------------
  static void _downloadBytesWeb(Uint8List bytes, String filename) {
    final blob = html.Blob([bytes], 'application/pdf');
    final url = html.Url.createObjectUrlFromBlob(blob);

    final anchor = html.AnchorElement(href: url)
      ..download = filename
      ..click();

    html.Url.revokeObjectUrl(url);
  }
}
