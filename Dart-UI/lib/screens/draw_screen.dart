import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';
import '../utils/colors.dart';
import '../utils/app_text.dart';
import '../widgets/bottom_nav_bar.dart';
import '../services/app_settings_service.dart';
import '../services/content_service.dart';

class DrawScreen extends StatefulWidget {
  final bool showBottomNav;
  final ValueChanged<int>? onTabChanged;

  const DrawScreen({super.key, this.showBottomNav = true, this.onTabChanged});

  @override
  State<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends State<DrawScreen> {
  List<DrawPoint> _points = [];
  Color _currentColor = Colors.black;
  double _currentStrokeWidth = 3.0;
  bool _isEraser = false;
  final GlobalKey _canvasKey = GlobalKey();
  List<Color> _aiSuggestedColors = [];
  bool _paletteBusy = false;

  final List<Color> _colorPalette = [
    Colors.black,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.yellow,
    Colors.orange,
    Colors.purple,
    Colors.pink,
    Colors.brown,
    Colors.cyan,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'Studio Sáng Tạo',
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.text,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
            onPressed: _uploadFromGallery,
          ),
          IconButton(
            icon: const Icon(Icons.undo, color: AppColors.primary),
            onPressed: _undo,
          ),
          IconButton(
            icon: const Icon(Icons.clear, color: AppColors.primary),
            onPressed: _clearCanvas,
          ),
          IconButton(
            icon: const Icon(Icons.save, color: AppColors.primary),
            onPressed: _saveDrawing,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: RepaintBoundary(
                key: _canvasKey,
                child: CustomPaint(
                  painter: DrawingPainter(points: _points),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 50,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _colorPalette.length,
                    itemBuilder: (context, index) {
                      final color = _colorPalette[index];
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _currentColor = color;
                            _isEraser = false;
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: _currentColor == color && !_isEraser
                                ? Border.all(color: Colors.grey, width: 3)
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildToolButton(
                      icon: Icons.brush,
                      label: 'Bút vẽ',
                      isActive: !_isEraser,
                      onTap: () {
                        setState(() {
                          _isEraser = false;
                        });
                      },
                    ),
                    _buildToolButton(
                      icon: Icons.cleaning_services,
                      label: 'Tẩy',
                      isActive: _isEraser,
                      onTap: () {
                        setState(() {
                          _isEraser = true;
                        });
                      },
                    ),
                    _buildToolButton(
                      icon: Icons.color_lens,
                      label: 'Màu',
                      isActive: false,
                      onTap: _pickCustomColor,
                    ),
                    _buildToolButton(
                      icon: Icons.auto_awesome,
                      label: _paletteBusy ? '…' : 'AI màu',
                      isActive: false,
                      onTap: _paletteBusy ? () {} : _suggestColorsByAi,
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Slider(
                            value: _currentStrokeWidth,
                            min: 1,
                            max: 20,
                            onChanged: (value) {
                              setState(() {
                                _currentStrokeWidth = value;
                              });
                            },
                            activeColor: AppColors.primary,
                          ),
                          Text(
                            'Độ dày: ${_currentStrokeWidth.toStringAsFixed(0)}px',
                            style: GoogleFonts.inter(fontSize: 11, color: AppColors.textLight),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (_aiSuggestedColors.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _aiSuggestedColors
                        .map(
                          (c) => GestureDetector(
                            onTap: () => setState(() => _currentColor = c),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: c,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.black12),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.showBottomNav
          ? BottomNavBar(
              currentIndex: 2,
              onTap: _handleTabTap,
            )
          : null,
    );
  }

  Widget _buildToolButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isActive ? AppColors.primary : Colors.grey[200],
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isActive ? Colors.white : AppColors.text,
              size: 24,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              color: isActive ? AppColors.primary : AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }

  void _pickCustomColor() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chọn màu'),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: _currentColor,
            onColorChanged: (color) {
              setState(() {
                _currentColor = color;
                _isEraser = false;
              });
            },
            showLabel: true,
            pickerAreaHeightPercent: 0.8,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _points.add(DrawPoint(
        offset: details.localPosition,
        color: _isEraser ? Colors.white : _currentColor,
        strokeWidth: _currentStrokeWidth,
        isEraser: _isEraser,
      ));
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _points.add(DrawPoint(
        offset: details.localPosition,
        color: _isEraser ? Colors.white : _currentColor,
        strokeWidth: _currentStrokeWidth,
        isEraser: _isEraser,
      ));
    });
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() {
      _points.add(DrawPoint(
        offset: Offset.infinite,
        color: Colors.transparent,
        strokeWidth: 0,
        isEraser: false,
        isEnd: true,
      ));
    });
  }

  void _undo() {
    setState(() {
      if (_points.isNotEmpty) {
        for (int i = _points.length - 1; i >= 0; i--) {
          if (_points[i].isEnd) {
            _points.removeRange(i, _points.length);
            break;
          }
        }
        if (_points.isNotEmpty && !_points.last.isEnd) {
          _points.clear();
        }
      }
    });
  }

  void _clearCanvas() {
    setState(() {
      _points.clear();
    });
  }

  Future<void> _saveDrawing() async {
    if (_points.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bạn chưa vẽ gì để đăng.')),
      );
      return;
    }
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool isPublic = true;
    bool aiBusy = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setDialog) => AlertDialog(
          title: const Text('Đăng tác phẩm'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề',
                    hintText: 'Ví dụ: Bức tranh hoàng hôn',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả (tuỳ chọn)',
                  ),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: aiBusy
                      ? null
                      : () async {
                          setDialog(() => aiBusy = true);
                          final png = await _exportDrawingPng();
                          if (!mounted) return;
                          if (png == null) {
                            setDialog(() => aiBusy = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Không thể xuất ảnh từ canvas')),
                            );
                            return;
                          }
                          final locale = AppSettingsService.instance.languageCode;
                          final r = await ContentService.suggestArtworkDescription(
                            title: titleCtrl.text,
                            imageBytes: png,
                            mimeType: 'image/png',
                            locale: locale,
                          );
                          if (!mounted) return;
                          setDialog(() => aiBusy = false);
                          if (r.description != null) {
                            if (r.title != null && r.title!.trim().isNotEmpty) {
                              titleCtrl.text = r.title!.trim();
                            }
                            descCtrl.text = r.description!;
                            setDialog(() {});
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(context.t(r.errorKey ?? 'aiFailed'))),
                            );
                          }
                        },
                  icon: aiBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(context.t('aiSuggestDescription')),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Checkbox(
                      value: isPublic,
                      onChanged: (v) => setDialog(() => isPublic = v ?? true),
                    ),
                    const Expanded(child: Text('Công khai trên cộng đồng')),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Đăng'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (confirmed != true) return;
    final title = titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tiêu đề tác phẩm')),
      );
      return;
    }
    final imageBytes = await _exportDrawingPng();
    if (imageBytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể xuất ảnh từ canvas')),
      );
      return;
    }
    final imageUrl = await ContentService.uploadArtworkImageBytes(
      imageBytes,
      filename: 'drawing-${DateTime.now().millisecondsSinceEpoch}.png',
    );
    if (!mounted) return;
    if (imageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload ảnh thất bại.')),
      );
      return;
    }
    final created = await ContentService.createArtwork(
      title: title,
      description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
      imageUrl: imageUrl,
      sourceType: 'draw',
      isPublic: isPublic,
    );
    if (!mounted) return;
    if (created == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng tác phẩm thất bại. Kiểm tra đăng nhập/API.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đăng tác phẩm thành công!')),
    );
  }

  Future<Uint8List?> _exportDrawingPng() async {
    final boundary =
        _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes?.buffer.asUint8List();
  }

  Future<void> _uploadFromGallery() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final detectedObject = _inferObjectLabel(picked.name);
    final bytes = await picked.readAsBytes();
    final imageUrl = await ContentService.uploadArtworkImageBytes(
      bytes,
      filename: picked.name,
    );
    if (!mounted) return;
    if (imageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload ảnh thất bại.')),
      );
      return;
    }
    final titleCtrl = TextEditingController(text: picked.name);
    final descCtrl = TextEditingController();
    final mime = _mimeForFilename(picked.name);
    bool aiBusy = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setDialog) => AlertDialog(
          title: const Text('Đăng tác phẩm từ thư viện'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Tiêu đề'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Mô tả'),
                  maxLines: 2,
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: aiBusy
                      ? null
                      : () async {
                          setDialog(() => aiBusy = true);
                          final locale = AppSettingsService.instance.languageCode;
                          final r = await ContentService.suggestArtworkDescription(
                            title: titleCtrl.text,
                            imageBytes: bytes,
                            mimeType: mime,
                            locale: locale,
                          );
                          if (!mounted) return;
                          setDialog(() => aiBusy = false);
                          if (r.description != null) {
                            if (r.title != null && r.title!.trim().isNotEmpty) {
                              titleCtrl.text = r.title!.trim();
                            }
                            descCtrl.text = r.description!;
                            setDialog(() {});
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(context.t(r.errorKey ?? 'aiFailed'))),
                            );
                          }
                        },
                  icon: aiBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(context.t('aiSuggestDescription')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Đăng')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final created = await ContentService.createArtwork(
      title: titleCtrl.text.trim().isEmpty ? picked.name : titleCtrl.text.trim(),
      description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
      imageUrl: imageUrl,
      sourceType: 'upload',
      isPublic: true,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          created == null
              ? 'Đăng thất bại.'
              : 'Đăng tác phẩm thành công! Gợi ý chủ đề: $detectedObject',
        ),
      ),
    );
  }

  String _brushHexRgb(Color c) {
    return '#${c.red.toRadixString(16).padLeft(2, '0')}'
        '${c.green.toRadixString(16).padLeft(2, '0')}'
        '${c.blue.toRadixString(16).padLeft(2, '0')}'.toUpperCase();
  }

  Future<void> _suggestColorsByAi() async {
    if (_paletteBusy) return;
    if (_points.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('aiPaletteNeedDrawing'))),
      );
      return;
    }
    setState(() => _paletteBusy = true);
    final png = await _exportDrawingPng();
    if (!mounted) return;
    if (png == null) {
      setState(() => _paletteBusy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể xuất ảnh từ canvas')),
      );
      return;
    }
    final r = await ContentService.suggestDrawPalette(
      imageBytes: png,
      mimeType: 'image/png',
      locale: AppSettingsService.instance.languageCode,
      accentHex: _brushHexRgb(_currentColor),
    );
    if (!mounted) return;
    setState(() => _paletteBusy = false);
    if (r.colors != null && r.colors!.isNotEmpty) {
      setState(() => _aiSuggestedColors = r.colors!);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('aiPaletteDone'))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t(r.errorKey ?? 'aiFailed'))),
      );
    }
  }

  String _mimeForFilename(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/png';
  }

  String _inferObjectLabel(String name) {
    final s = name.toLowerCase();
    if (s.contains('flower') || s.contains('hoa')) return 'Hoa lá';
    if (s.contains('house') || s.contains('nha')) return 'Phong cảnh';
    if (s.contains('cat') || s.contains('dog') || s.contains('pet')) return 'Động vật';
    if (s.contains('face') || s.contains('portrait') || s.contains('chan_dung')) {
      return 'Chân dung';
    }
    return 'Vẽ cơ bản';
  }

  void _handleTabTap(int index) {
    if (widget.onTabChanged != null) {
      widget.onTabChanged!(index);
      return;
    }
    if (index == 0) {
      Navigator.pushReplacementNamed(context, '/');
    } else if (index == 1) {
      Navigator.pushReplacementNamed(context, '/tutorials');
    } else if (index == 3) {
      Navigator.pushReplacementNamed(context, '/explore');
    } else if (index == 4) {
      Navigator.pushReplacementNamed(context, '/profile');
    }
  }
}

class DrawPoint {
  final Offset offset;
  final Color color;
  final double strokeWidth;
  final bool isEraser;
  final bool isEnd;

  DrawPoint({
    required this.offset,
    required this.color,
    required this.strokeWidth,
    this.isEraser = false,
    this.isEnd = false,
  });
}

class DrawingPainter extends CustomPainter {
  final List<DrawPoint> points;

  DrawingPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (int i = 0; i < points.length - 1; i++) {
      if (points[i].offset == Offset.infinite) continue;
      if (points[i + 1].offset == Offset.infinite) continue;

      paint.color = points[i].color;
      paint.strokeWidth = points[i].strokeWidth;

      canvas.drawLine(points[i].offset, points[i + 1].offset, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}