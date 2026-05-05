import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/challenge.dart';
import '../services/content_service.dart';
import '../services/auth_service.dart';
import '../utils/app_text.dart';
import '../utils/colors.dart';
import '../utils/ui_constants.dart';
import 'challenge_detail_screen.dart';
import 'create_challenge_screen.dart';

class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  List<Challenge> _challenges = [];
  bool _loading = true;
  String _myUserId = '';
  String _tab = 'all';
  String _status = 'all';
  String _sort = 'deadline_asc';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final profile = await AuthService.fetchProfile();
    final data = await ContentService.fetchChallenges();
    if (!mounted) return;
    setState(() {
      _myUserId = (profile?['id'] ?? '').toString();
      _challenges = data;
      _loading = false;
    });
  }

  Future<void> _create() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CreateChallengeScreen()),
    );
    if (created == true) _load();
  }

  List<Challenge> _visibleChallenges() {
    Iterable<Challenge> out = _challenges;
    if (_tab == 'accepted') {
      out = out.where((c) => c.isAccepted);
    } else if (_tab == 'mine') {
      out = out.where((c) => c.createdBy == _myUserId);
    }
    if (_status == 'open') {
      out = out.where((c) => _effectiveStatus(c) == 'open');
    } else if (_status == 'closed') {
      out = out.where((c) => _effectiveStatus(c) == 'closed');
    }
    final list = out.toList();
    list.sort((a, b) => a.deadline.compareTo(b.deadline));
    if (_sort == 'deadline_desc') {
      return list.reversed.toList();
    }
    return list;
  }

  String _effectiveStatus(Challenge c) {
    if (c.deadline.isBefore(DateTime.now())) return 'closed';
    return c.status;
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleChallenges();
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('challengeTitle')),
        actions: [
          IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: _create),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(UiConstants.pagePadding - 4),
                itemCount: visible.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              label: Text(context.t('challengeFilterAll')),
                              selected: _tab == 'all',
                              visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
                              labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                              onSelected: (_) => setState(() => _tab = 'all'),
                            ),
                            ChoiceChip(
                              label: Text(context.t('challengeFilterAccepted')),
                              selected: _tab == 'accepted',
                              visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
                              labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                              onSelected: (_) => setState(() => _tab = 'accepted'),
                            ),
                            ChoiceChip(
                              label: Text(context.t('challengeFilterMine')),
                              selected: _tab == 'mine',
                              visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
                              labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                              onSelected: (_) => setState(() => _tab = 'mine'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _status,
                                isExpanded: true,
                                borderRadius: BorderRadius.circular(12),
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.filter_alt_outlined, size: 18),
                                  border: OutlineInputBorder(
                          borderRadius: UiConstants.brL,
                                  ),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                  filled: true,
                                  fillColor: Theme.of(context).cardColor,
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 'all',
                                    child: Text(
                                      context.t('challengeFilterAll'),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: GoogleFonts.inter(fontSize: 13),
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'open',
                                    child: Text(
                                      context.t('challengeStatusOpen'),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: GoogleFonts.inter(fontSize: 13),
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'closed',
                                    child: Text(
                                      context.t('challengeStatusClosed'),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: GoogleFonts.inter(fontSize: 13),
                                    ),
                                  ),
                                ],
                                onChanged: (v) => setState(() => _status = v ?? 'all'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _sort,
                                isExpanded: true,
                                borderRadius: BorderRadius.circular(12),
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.swap_vert_rounded, size: 18),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                  filled: true,
                                  fillColor: Theme.of(context).cardColor,
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 'deadline_asc',
                                    child: Text(
                                      context.t('sortDeadlineAsc'),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: GoogleFonts.inter(fontSize: 13),
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'deadline_desc',
                                    child: Text(
                                      context.t('sortDeadlineDesc'),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: GoogleFonts.inter(fontSize: 13),
                                    ),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _sort = v ?? 'deadline_asc'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    );
                  }
                  final c = visible[index - 1];
                  final status = _effectiveStatus(c);
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChallengeDetailScreen(challengeId: c.id),
                        ),
                      );
                      if (!mounted) return;
                      _load();
                    },
                    child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: UiConstants.brL,
                      border: Border.all(color: Colors.black12.withValues(alpha: 0.08)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.emoji_events_rounded, color: AppColors.primary, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                c.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 16),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${context.t('byPrefix')} ${c.creatorName} @${c.creatorUsername}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(fontSize: 13, color: AppColors.textLight),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _infoPill(
                              icon: Icons.schedule_rounded,
                              label:
                                  '${context.t('challengeDeadline')}: ${c.deadline.toLocal().toString().substring(0, 16)}',
                            ),
                            _statusPill(context, status),
                            if (c.isAccepted) _joinedPill(context),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${context.t('participants')}: ${c.participantCount} | '
                          '${context.t('submissions')}: ${c.submissionCount}',
                          style: GoogleFonts.inter(fontSize: 13, color: AppColors.textLight),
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

  Widget _infoPill({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textLight),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 230),
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(fontSize: 12, color: AppColors.textLight),
            ),
                          ),
        ],
      ),
    );
  }

  Widget _statusPill(BuildContext context, String status) {
    final isOpen = status == 'open';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isOpen
            ? Colors.green.withValues(alpha: 0.12)
            : Colors.grey.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isOpen ? context.t('challengeStatusOpen') : context.t('challengeStatusClosed'),
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isOpen ? Colors.green.shade700 : Colors.grey.shade700,
        ),
      ),
    );
  }

  Widget _joinedPill(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        context.t('challengeFilterAccepted'),
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
