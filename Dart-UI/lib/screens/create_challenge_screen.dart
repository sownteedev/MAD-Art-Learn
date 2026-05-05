import 'package:flutter/material.dart';
import '../services/app_settings_service.dart';
import '../services/content_service.dart';
import '../utils/app_text.dart';

class CreateChallengeScreen extends StatefulWidget {
  const CreateChallengeScreen({super.key});

  @override
  State<CreateChallengeScreen> createState() => _CreateChallengeScreenState();
}

class _CreateChallengeScreenState extends State<CreateChallengeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ideaController = TextEditingController();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _criteriaController = TextEditingController();
  DateTime? _deadline;
  bool _saving = false;
  bool _aiBusy = false;

  @override
  void dispose() {
    _ideaController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _criteriaController.dispose();
    super.dispose();
  }

  Future<void> _runChallengeAi() async {
    final idea = _ideaController.text.trim();
    if (idea.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('aiNeedIdea'))),
      );
      return;
    }
    setState(() => _aiBusy = true);
    final locale = AppSettingsService.instance.languageCode;
    final r = await ContentService.suggestChallengeDraft(
      idea: idea,
      locale: locale,
    );
    if (!mounted) return;
    setState(() => _aiBusy = false);
    if (r.errorKey == null && r.title != null && r.description != null) {
      _titleController.text = r.title!;
      _descriptionController.text = r.description!;
      _criteriaController.text = r.criteria ?? '';
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t(r.errorKey ?? 'aiFailed'))),
      );
    }
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 23, minute: 59),
    );
    if (time == null) return;
    setState(() {
      _deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_deadline == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('challengeDeadlinePickRequired'))),
      );
      return;
    }
    setState(() => _saving = true);
    final ok = await ContentService.createChallenge(
      title: _titleController.text,
      description: _descriptionController.text,
      criteria: _criteriaController.text,
      deadline: _deadline!,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('challengeCreateFailed'))),
      );
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('challengeCreate'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _ideaController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: context.t('aiChallengeIdeaLabel'),
                hintText: context.t('aiChallengeIdeaHint'),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _aiBusy ? null : _runChallengeAi,
                icon: _aiBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(context.t('aiSuggestChallenge')),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(labelText: context.t('challengeTitleField')),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? context.t('challengeTitleRequired') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              decoration: InputDecoration(labelText: context.t('challengeDescField')),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? context.t('challengeDescRequired') : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _criteriaController,
              maxLines: 3,
              decoration: InputDecoration(labelText: context.t('challengeCriteriaField')),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.t('challengeDeadline')),
              subtitle: Text(
                _deadline == null
                    ? context.t('challengeDeadlineNotSelected')
                    : _deadline!.toLocal().toString().substring(0, 16),
              ),
              trailing: const Icon(Icons.event),
              onTap: _pickDeadline,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(context.t('challengeSubmit')),
            ),
          ],
        ),
      ),
    );
  }
}
