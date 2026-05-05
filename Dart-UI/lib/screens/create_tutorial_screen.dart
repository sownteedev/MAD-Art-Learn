import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../services/content_service.dart';
import '../utils/colors.dart';
import '../models/tutorial.dart';

class CreateTutorialScreen extends StatefulWidget {
  final Tutorial? initialTutorial;

  const CreateTutorialScreen({super.key, this.initialTutorial});

  @override
  State<CreateTutorialScreen> createState() => _CreateTutorialScreenState();
}

class _CreateTutorialScreenState extends State<CreateTutorialScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _category = 'Vẽ';
  String? _bannerUrl;
  bool _saving = false;

  final List<_StepInput> _steps = [_StepInput()];
  final List<_MaterialInput> _materials = [_MaterialInput()];

  bool get _isEdit => widget.initialTutorial != null;

  @override
  void initState() {
    super.initState();
    _bootstrapInitial();
  }

  void _bootstrapInitial() {
    final t = widget.initialTutorial;
    if (t == null) return;
    _titleCtrl.text = t.title;
    _descCtrl.text = t.description;
    _category = t.category;
    _bannerUrl = t.thumbnailUrl;

    _steps.clear();
    final stepList = t.steps ?? [];
    if (stepList.isEmpty) {
      _steps.add(_StepInput());
    } else {
      for (final s in stepList) {
        _steps.add(_StepInput.fromValues(
          title: s.title,
          content: s.content,
          imageUrl: s.imageUrl,
        ));
      }
    }

    _materials.clear();
    final mList = t.materials ?? [];
    if (mList.isEmpty) {
      _materials.add(_MaterialInput());
    } else {
      for (final m in mList) {
        _materials.add(_MaterialInput.fromValues(
          name: m.name,
          quantity: m.quantity,
          note: m.note,
        ));
      }
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    for (final s in _steps) {
      s.dispose();
    }
    for (final m in _materials) {
      m.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          _isEdit ? 'Sửa bài hướng dẫn' : 'Tạo bài hướng dẫn mới',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          OutlinedButton.icon(
            onPressed: _pickBannerImage,
            icon: const Icon(Icons.image_outlined),
            label: Text(_bannerUrl == null ? 'Chọn ảnh banner' : 'Đổi ảnh banner'),
          ),
          if ((_bannerUrl ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                _bannerUrl!,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Tiêu đề',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            items: const [
              DropdownMenuItem(value: 'Vẽ', child: Text('Vẽ')),
              DropdownMenuItem(value: 'Thủ công', child: Text('Thủ công')),
            ],
            onChanged: (v) => setState(() => _category = v ?? 'Vẽ'),
            decoration: const InputDecoration(
              labelText: 'Danh mục',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Mô tả',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          _sectionHeader(
            'Các bước hướng dẫn',
            onAdd: () => setState(() => _steps.add(_StepInput())),
          ),
          const SizedBox(height: 8),
          ...List.generate(_steps.length, (i) => _buildStepCard(i)),
          const SizedBox(height: 18),
          _sectionHeader(
            'Vật liệu',
            onAdd: () => setState(() => _materials.add(_MaterialInput())),
          ),
          const SizedBox(height: 8),
          ...List.generate(_materials.length, (i) => _buildMaterialCard(i)),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isEdit ? 'Lưu thay đổi' : 'Đăng bài hướng dẫn'),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, {required VoidCallback onAdd}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          onPressed: onAdd,
          icon: const Icon(Icons.add_circle, color: AppColors.primary),
        ),
      ],
    );
  }

  Widget _buildStepCard(int index) {
    final s = _steps[index];
    return Card(
      color: Theme.of(context).cardColor,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  child: Text('${index + 1}', style: const TextStyle(color: AppColors.primary)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Bước ${index + 1}',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                  ),
                ),
                if (_steps.length > 1)
                  IconButton(
                    onPressed: () {
                      setState(() {
                        final removed = _steps.removeAt(index);
                        removed.dispose();
                      });
                    },
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                  ),
              ],
            ),
            TextField(
              controller: s.titleCtrl,
              decoration: const InputDecoration(labelText: 'Tiêu đề bước'),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: s.contentCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Nội dung'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _pickStepImage(s),
              icon: const Icon(Icons.image_outlined),
              label: Text(
                s.imageUrl == null ? 'Thêm ảnh minh họa' : 'Đổi ảnh minh họa',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMaterialCard(int index) {
    final m = _materials[index];
    return Card(
      color: Theme.of(context).cardColor,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Vật liệu ${index + 1}',
                    style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                  ),
                ),
                if (_materials.length > 1)
                  IconButton(
                    onPressed: () {
                      setState(() {
                        final removed = _materials.removeAt(index);
                        removed.dispose();
                      });
                    },
                    icon: const Icon(Icons.delete, color: Colors.redAccent),
                  ),
              ],
            ),
            TextField(
              controller: m.nameCtrl,
              decoration: const InputDecoration(labelText: 'Tên vật liệu'),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: m.quantityCtrl,
              decoration: const InputDecoration(labelText: 'Số lượng'),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: m.noteCtrl,
              decoration: const InputDecoration(labelText: 'Ghi chú'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickStepImage(_StepInput step) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final uploaded = await ContentService.uploadArtworkImageBytes(
      bytes,
      filename: picked.name,
    );
    if (uploaded == null) return;
    if (!mounted) return;
    setState(() => step.imageUrl = uploaded);
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    if (title.isEmpty || desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập tiêu đề và mô tả')),
      );
      return;
    }
    final parsedSteps = _steps
        .map(
          (s) => {
            'title': s.titleCtrl.text.trim(),
            'content': s.contentCtrl.text.trim(),
            'imageUrl': s.imageUrl,
          },
        )
        .where((s) => (s['title'] ?? '').isNotEmpty && (s['content'] ?? '').isNotEmpty)
        .toList();
    if (parsedSteps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cần ít nhất 1 bước hợp lệ')),
      );
      return;
    }

    final parsedMaterials = _materials
        .map(
          (m) => {
            'name': m.nameCtrl.text.trim(),
            'quantity': m.quantityCtrl.text.trim(),
            'note': m.noteCtrl.text.trim(),
          },
        )
        .toList();

    setState(() => _saving = true);
    final created = _isEdit
        ? await ContentService.updateTutorial(
            tutorialId: widget.initialTutorial!.id,
            title: title,
            category: _category,
            description: desc,
            thumbnailUrl: _bannerUrl,
            steps: parsedSteps,
            materials: parsedMaterials,
          )
        : await ContentService.createTutorial(
            title: title,
            category: _category,
            description: desc,
            thumbnailUrl: _bannerUrl,
            steps: parsedSteps,
            materials: parsedMaterials,
          );
    if (!mounted) return;
    setState(() => _saving = false);
    if (created == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tạo bài hướng dẫn thất bại')),
      );
      return;
    }
    Navigator.pop(context, created);
  }

  Future<void> _pickBannerImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final uploaded = await ContentService.uploadArtworkImageBytes(
      bytes,
      filename: picked.name,
    );
    if (uploaded == null || !mounted) return;
    setState(() => _bannerUrl = uploaded);
  }
}

class _StepInput {
  final titleCtrl = TextEditingController();
  final contentCtrl = TextEditingController();
  String? imageUrl;

  _StepInput();

  _StepInput.fromValues({
    required String title,
    required String content,
    this.imageUrl,
  }) {
    titleCtrl.text = title;
    contentCtrl.text = content;
  }

  void dispose() {
    titleCtrl.dispose();
    contentCtrl.dispose();
  }
}

class _MaterialInput {
  final nameCtrl = TextEditingController();
  final quantityCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  _MaterialInput();

  _MaterialInput.fromValues({
    required String name,
    String? quantity,
    String? note,
  }) {
    nameCtrl.text = name;
    quantityCtrl.text = quantity ?? '';
    noteCtrl.text = note ?? '';
  }

  void dispose() {
    nameCtrl.dispose();
    quantityCtrl.dispose();
    noteCtrl.dispose();
  }
}

