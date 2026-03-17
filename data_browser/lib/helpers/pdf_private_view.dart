import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class PrivatePdfViewer extends StatelessWidget {
  final Uint8List data;
  final String title;

  const PrivatePdfViewer({super.key, required this.data, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontSize: 14)),
        centerTitle: true,
      ),
      body: SfPdfViewer.memory(data),
    );
  }
}
