import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Geser dan cubit (atau scroll) untuk mengatur foto. Mengembalikan PNG persegi lewat Navigator.pop.
class CropPhotoPage extends StatefulWidget {
  const CropPhotoPage({super.key, required this.bytes, required this.width, required this.height});

  final Uint8List bytes;
  final int width;
  final int height;

  /// Sisi hasil potong (px). PNG 600x600 selalu di bawah batas server 2 MB.
  static const outputSize = 600;

  @override
  State<CropPhotoPage> createState() => _CropPhotoPageState();
}

class _CropPhotoPageState extends State<CropPhotoPage> {
  final _boundary = GlobalKey();
  TransformationController? _controller;
  double _side = 0;
  bool _saving = false;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    setState(() => _saving = true);
    final render = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: CropPhotoPage.outputSize / _side);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (mounted) Navigator.of(context).pop(data!.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Atur foto', style: TextStyle(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: _saving ? null : _done,
            child: const Text('Pakai', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final side = box.biggest.shortestSide - 32;
            // Skala awal: sisi terpendek foto pas memenuhi bingkai.
            final scale = side / (widget.width < widget.height ? widget.width : widget.height);
            final w = widget.width * scale, h = widget.height * scale;
            if (side != _side) {
              _side = side;
              _controller?.dispose();
              _controller = TransformationController(Matrix4.translationValues((side - w) / 2, (side - h) / 2, 0));
            }
            return Center(
              child: SizedBox.square(
                dimension: side,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      key: _boundary,
                      child: ClipRect(
                        child: InteractiveViewer(
                          transformationController: _controller,
                          constrained: false,
                          minScale: 1,
                          maxScale: 5,
                          child: Image.memory(widget.bytes, width: w, height: h, fit: BoxFit.fill),
                        ),
                      ),
                    ),
                    // Panduan lingkaran, tidak ikut tersimpan.
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
