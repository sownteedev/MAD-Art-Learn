import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/artwork.dart';
import '../models/creative_project.dart';
import '../services/content_service.dart';
import '../utils/app_text.dart';
import '../utils/colors.dart';
import '../utils/ui_constants.dart';
import 'artwork_detail_screen.dart';

class CreativeProjectDetailScreen extends StatefulWidget {
  final String projectId;

  const CreativeProjectDetailScreen({super.key, required this.projectId});

  @override
  State<CreativeProjectDetailScreen> createState() => _CreativeProjectDetailScreenState();
}

class _CreativeProjectDetailScreenState extends State<CreativeProjectDetailScreen> {
  CreativeProjectDetail? _detail;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final d = await ContentService.fetchCreativeProjectDetail(widget.projectId);
    if (!mounted) return;
    setState(() {
      _detail = d;
      _loading = false;
    });
  }

  Future<void> _confirmDeleteProject() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.t('creativeProjectDelete')),
        content: Text(context.t('creativeProjectDeleteConfirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(context.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(context.t('delete'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final deleted = await ContentService.deleteCreativeProject(widget.projectId);
    if (!mounted) return;
    if (deleted) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('creativeProjectLoadFailed'))),
      );
    }
  }

  Future<void> _openAddArtwork() async {
    final available = await ContentService.fetchAvailableArtworksForProject(widget.projectId);
    if (!mounted) return;
    if (available.isEmpty) {
      final mine = await ContentService.fetchMyArtworks();
      if (!mounted) return;
      final key =
          mine.isEmpty ? 'creativeProjectNoOwnArtworks' : 'creativeProjectNoAvailableArtworks';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t(key))),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(context.t('creativeProjectAddArtwork'),
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                itemCount: available.length,
                itemBuilder: (_, i) {
                  final a = available[i];
                  return ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl: a.imageUrl,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                    title: Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () async {
                      Navigator.pop(ctx);
                      final d = await ContentService.addArtworkToCreativeProject(
                        widget.projectId,
                        a.id,
                      );
                      if (!mounted) return;
                      if (d != null) {
                        setState(() => _detail = d);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _removeArtwork(Artwork a) async {
    final d = await ContentService.removeArtworkFromCreativeProject(widget.projectId, a.id);
    if (!mounted) return;
    if (d != null) setState(() => _detail = d);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(context.t('creativeProjectsTitle'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_detail == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.t('creativeProjectsTitle'))),
        body: Center(child: Text(context.t('creativeProjectLoadFailed'))),
      );
    }
    final d = _detail!;
    return Scaffold(
      appBar: AppBar(
        title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _confirmDeleteProject,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddArtwork,
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_photo_alternate_outlined),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(UiConstants.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (d.description != null && d.description!.trim().isNotEmpty)
                Text(d.description!, style: Theme.of(context).textTheme.bodyMedium),
              if (d.description != null && d.description!.trim().isNotEmpty)
                const SizedBox(height: 16),
              Text(context.t('creativeProjectArtworks'), style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              if (d.artworks.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      context.t('creativeProjectNoArtworks'),
                      style: TextStyle(color: Theme.of(context).hintColor),
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: d.artworks.length,
                  itemBuilder: (_, i) {
                    final a = d.artworks[i];
                    return Material(
                      color: Theme.of(context).cardColor,
                      borderRadius: UiConstants.brM,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ArtworkDetailScreen(artwork: a),
                            ),
                          ).then((_) => _load());
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CachedNetworkImage(
                              imageUrl: a.imageUrl,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Material(
                                color: Colors.black54,
                                shape: const CircleBorder(),
                                child: IconButton(
                                  icon: const Icon(Icons.close, color: Colors.white, size: 18),
                                  onPressed: () => _removeArtwork(a),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                color: Colors.black45,
                                child: Text(
                                  a.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontSize: 11),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
