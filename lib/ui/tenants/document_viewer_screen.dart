import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path/path.dart' as p;

class DocumentViewerScreen extends StatelessWidget {
  final String filePath;

  const DocumentViewerScreen({super.key, required this.filePath});

  @override
  Widget build(BuildContext context) {
    final String extension = p.extension(filePath).toLowerCase();
    final String fileName = p.basename(filePath);
    final bool isPdf = extension == '.pdf';

    return Scaffold(
      backgroundColor: Colors.black, // Dark background is best for viewing media
      appBar: AppBar(
        title: Text(fileName, style: const TextStyle(fontSize: 16)),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: isPdf
          ? PDFView(
        filePath: filePath,
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: false,
        pageFling: true,
        pageSnap: true,
        fitPolicy: FitPolicy.BOTH,
      )
          : Center(
        child: InteractiveViewer(
          panEnabled: true,
          minScale: 0.5,
          maxScale: 4.0, // Allows 4x zoom on documents
          child: Image.file(
            File(filePath),
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
