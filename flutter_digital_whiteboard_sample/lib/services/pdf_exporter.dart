// pdf_exporter.dart

import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'dart:typed_data';


// CONDITIONAL IMPORT HERE (Step 3)
import 'web_download.dart'

    if (dart.library.io) 'web_download_stub.dart';

class PdfExporter {
  static Future<void> exportWhiteboardPdf({
    required Uint8List pngBytes,
    String filename = 'whiteboard.pdf',
  }) async {
    final doc = pw.Document();

    final pdfImage = pw.MemoryImage(pngBytes);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context ctx) {
          return pw.Center(
            child: pw.FittedBox(
              child: pw.Image(pdfImage),
            ),
          );
        },
      ),
    );

    final pdfBytes = await doc.save();

    // This call works on web, and safely fails on non-web.
    downloadBytesWeb(pdfBytes, filename);
  }
}
