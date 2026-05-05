import 'package:flutter/material.dart';
import '../models/artwork.dart';
import '../models/challenge.dart';
import '../services/auth_service.dart';
import '../services/content_service.dart';
import '../utils/app_text.dart';

class ChallengeDetailScreen extends StatefulWidget {
  final String challengeId;
  const ChallengeDetailScreen({super.key, required this.challengeId});

  @override
  State<ChallengeDetailScreen> createState() => _ChallengeDetailScreenState();
}

class _ChallengeDetailScreenState extends State<ChallengeDetailScreen> {
  Challenge? _challenge;
  List<ChallengeSubmission> _submissions = [];
  List<Artwork> _myArtworks = [];
  String _myUserId = '';
  String? _selectedArtworkId;
  final TextEditingController _noteController = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final profile = await AuthService.fetchProfile();
    final detail = await ContentService.fetchChallengeDetail(widget.challengeId);
    final myArtworks = await ContentService.fetchMyArtworks();
    if (!mounted) return;
    setState(() {
      _myUserId = (profile?['id'] ?? '').toString();
      _challenge = detail?['challenge'] as Challenge?;
      _submissions = (detail?['submissions'] as List<ChallengeSubmission>?) ?? [];
      _myArtworks = myArtworks;
      _selectedArtworkId = _submissions
          .where((s) => s.userId == _myUserId)
          .map((s) => s.artworkId)
          .cast<String?>()
          .firstWhere((_) => true, orElse: () => null);
      _loading = false;
    });
  }

  bool get _isOwner => _challenge != null && _challenge!.createdBy == _myUserId;

  bool get _deadlinePassed =>
      _challenge != null && _challenge!.deadline.isBefore(DateTime.now());

  Future<void> _accept() async {
    final ok = await ContentService.acceptChallenge(widget.challengeId);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('challengeAcceptFailed'))),
      );
      return;
    }
    await _load();
  }

  Future<void> _submit() async {
    if (_selectedArtworkId == null || _selectedArtworkId!.isEmpty) return;
    final err = await ContentService.submitChallenge(
      challengeId: widget.challengeId,
      artworkId: _selectedArtworkId!,
      note: _noteController.text,
    );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.t('challengeSubmitSuccess'))),
    );
    await _load();
  }

  Future<void> _score(ChallengeSubmission s) async {
    final scoreController = TextEditingController(
      text: s.score == null ? '' : s.score!.toStringAsFixed(1),
    );
    final feedbackController = TextEditingController(text: s.feedback ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.t('challengeScoreTitle')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: scoreController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: context.t('challengeScoreInput')),
            ),
            TextField(
              controller: feedbackController,
              decoration: InputDecoration(labelText: context.t('challengeFeedbackInput')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.t('cancel'))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(context.t('save'))),
        ],
      ),
    );
    if (ok != true) return;
    final score = double.tryParse(scoreController.text.trim());
    if (score == null) return;
    final err = await ContentService.scoreChallengeSubmission(
      challengeId: widget.challengeId,
      submissionId: s.id,
      score: score,
      feedback: feedbackController.text,
    );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final challenge = _challenge;
    if (challenge == null) {
      return Scaffold(body: Center(child: Text(context.t('challengeLoadFailed'))));
    }

    final accepted = challenge.isAccepted || _isOwner;
    final canSubmit = accepted && !_deadlinePassed && challenge.status == 'open';

    return Scaffold(
      appBar: AppBar(title: Text(challenge.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(challenge.description),
          const SizedBox(height: 8),
          if ((challenge.criteria ?? '').trim().isNotEmpty)
            Text('${context.t('challengeCriteriaField')}: ${challenge.criteria}'),
          const SizedBox(height: 8),
          Text('${context.t('challengeDeadline')}: ${challenge.deadline.toLocal().toString().substring(0, 16)}'),
          Text(
            '${context.t('participants')}: ${challenge.participantCount} | '
            '${context.t('submissions')}: ${challenge.submissionCount}',
          ),
          const SizedBox(height: 12),
          if (!accepted)
            ElevatedButton(onPressed: _accept, child: Text(context.t('challengeAccept'))),
          if (canSubmit) ...[
            const Divider(),
            Text(context.t('challengeSubmitSection')),
            DropdownButtonFormField<String>(
              initialValue: _selectedArtworkId,
              items: _myArtworks
                  .map((a) => DropdownMenuItem(value: a.id, child: Text(a.title)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedArtworkId = v),
              decoration: InputDecoration(labelText: context.t('challengeSelectArtwork')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              decoration: InputDecoration(labelText: context.t('challengeNote')),
            ),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _submit, child: Text(context.t('challengeSubmitAction'))),
          ],
          const Divider(),
          Text(
            context.t('challengeLeaderboard'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ..._submissions.asMap().entries.map((entry) {
            final idx = entry.key;
            final s = entry.value;
            return Card(
              child: ListTile(
                leading: CircleAvatar(child: Text('${idx + 1}')),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${s.userName} @${s.userUsername}'),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: (s.artworkImageUrl.isNotEmpty &&
                              (s.artworkImageUrl.startsWith('http://') ||
                                  s.artworkImageUrl.startsWith('https://')))
                          ? Image.network(
                              s.artworkImageUrl,
                              width: 84,
                              height: 84,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 84,
                                height: 84,
                                color: Theme.of(context).cardColor,
                                alignment: Alignment.center,
                                child: const Icon(Icons.broken_image_outlined),
                              ),
                            )
                          : Container(
                              width: 84,
                              height: 84,
                              color: Theme.of(context).cardColor,
                              alignment: Alignment.center,
                              child: const Icon(Icons.image_not_supported_outlined),
                            ),
                    ),
                  ],
                ),
                subtitle: Text(
                  '${s.artworkTitle}\n${context.t('challengeScore')}: '
                  '${s.score?.toStringAsFixed(1) ?? context.t('challengeNotScored')}'
                  '${(s.feedback ?? '').isEmpty ? '' : '\n${context.t('challengeFeedback')}: ${s.feedback}'}',
                ),
                isThreeLine: true,
                trailing: _isOwner ? IconButton(icon: const Icon(Icons.edit), onPressed: () => _score(s)) : null,
              ),
            );
          }),
        ],
      ),
    );
  }
}
