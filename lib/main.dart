import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image/image.dart' as img;

void main() {
  runApp(const ScanApp());
}

class ScanApp extends StatelessWidget {
  const ScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '掃描文件',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const ScannerHomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class ScannerHomePage extends StatefulWidget {
  const ScannerHomePage({super.key});

  @override
  State<ScannerHomePage> createState() => _ScannerHomePageState();
}

class _ScannerHomePageState extends State<ScannerHomePage> {
  final List<Uint8List> _pageImages = [];
  bool _isScanning = false;

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
    });

    try {
      final scanner = MlKitDocumentScanner();
      final results = await scanner.startScanner(
        options: const DocumentScannerOptions(
          allowsGalleryImport: true,
          pageLimit: 20,
          resultFormat: ResultFormat.pdf,
        ),
      );

      if (results == null || results.isEmpty) {
        if (mounted) {
          setState(() {
            _isScanning = false;
          });
        }
        return;
      }

      final newImages = <Uint8List>[];
      for (final page in results) {
        final bytes = page.pageImage;
        if (bytes != null) {
          newImages.add(bytes);
        }
      }

      if (!mounted) {
        return;
      }
      setState(() {
        _pageImages.addAll(newImages);
        _isScanning = false;
      });
    } catch (e, stack) {
      debugPrint('掃描錯誤：$e\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('掃描失敗：$e'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isScanning = false;
        });
      }
    }
  }

  void _removePage(int index) {
    setState(() {
      _pageImages.removeAt(index);
    });
  }

  Future<void> _exportAndShare() async {
    if (_pageImages.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('沒有可匯出的頁面')),
      );
      return;
    }

    try {
      final pdf = pw.Document();

      for (final bytes in _pageImages) {
        final image = img.decodeImage(bytes);
        if (image == null) continue;

        final pngBytes = img.encodePng(image);
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (context) {
              return pw.Center(
                child: pw.Image(
                  pw.MemoryImage(pngBytes),
                  fit: pw.BoxFit.contain,
                ),
              );
            },
          ),
        );
      }

      final output = await getApplicationDocumentsDirectory();
      final file = File('${output.path}/掃描文件_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());

      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(file.path)],
        text: '掃描文件 PDF',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('匯出失敗：$e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildPageThumbnail(Uint8List bytes, int index) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            bytes,
            width: 120,
            height: 160,
            fit: BoxFit.cover,
          ),
        ),
        Positioned(
          right: 4,
          top: 4,
          child: InkWell(
            onTap: () => _removePage(index),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.8),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('掃描文件'),
        centerTitle: true,
      ),
      body: _isScanning
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('掃描中...'),
                ],
              ),
            )
          : _pageImages.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.document_scanner,
                    size: 80,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '尚未掃描任何頁面',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: 220,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _startScan,
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('開始掃描'),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.75,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: _pageImages.length,
                    itemBuilder: (context, index) {
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: _buildPageThumbnail(_pageImages[index], index),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton.icon(
                            onPressed: _startScan,
                            icon: const Icon(Icons.add_a_photo),
                            label: const Text('再掃描'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: _exportAndShare,
                            icon: const Icon(Icons.share),
                            label: const Text('匯出並分享 PDF'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
