import 'package:flutter/material.dart';
import '../services/content_service.dart';
import '../utils/app_text.dart';
import '../utils/ui_constants.dart';

class CreateCreativeProjectScreen extends StatefulWidget {
  const CreateCreativeProjectScreen({super.key});

  @override
  State<CreateCreativeProjectScreen> createState() => _CreateCreativeProjectScreenState();
}

class _CreateCreativeProjectScreenState extends State<CreateCreativeProjectScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    setState(() => _saving = true);
    final created = await ContentService.createCreativeProject(
      title: title,
      description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (created != null) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('creativeProjectLoadFailed'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('creativeProjectNew'))),
      body: ListView(
        padding: const EdgeInsets.all(UiConstants.pagePadding),
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: InputDecoration(
              labelText: context.t('creativeProjectTitleField'),
              border: OutlineInputBorder(borderRadius: UiConstants.brM),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: context.t('creativeProjectDescField'),
              border: OutlineInputBorder(borderRadius: UiConstants.brM),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(context.t('creativeProjectCreate')),
          ),
        ],
      ),
    );
  }
}
