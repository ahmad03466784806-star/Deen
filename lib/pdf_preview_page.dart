import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

const Color _pdfDeep = Color(0xFF062F2D);
const Color _pdfCream = Color(0xFFF4F0E6);

class PdfPreviewPage extends StatelessWidget {
  final String fileName;
  final Uint8List bytes;

  const PdfPreviewPage({
    super.key,
    required this.fileName,
    required this.bytes,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _pdfDeep,
        appBar: AppBar(
          title: Text(fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
          backgroundColor: _pdfDeep,
          foregroundColor: _pdfCream,
        ),
        body: PdfViewer.data(
          bytes,
          sourceName: fileName,
        ),
      );
}
