import 'package:flutter/material.dart';
import '../models/creative_project.dart';
import '../services/content_service.dart';
import '../utils/app_text.dart';
import '../utils/colors.dart';
import '../utils/ui_constants.dart';
import 'create_creative_project_screen.dart';
import 'creative_project_detail_screen.dart';

class CreativeProjectsScreen extends StatefulWidget {
  const CreativeProjectsScreen({super.key});

  @override
  State<CreativeProjectsScreen> createState() => _CreativeProjectsScreenState();
}

class _CreativeProjectsScreenState extends State<CreativeProjectsScreen> {
  List<CreativeProjectSummary> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await ContentService.fetchMyCreativeProjects();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('creativeProjectsTitle'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final ok = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const CreateCreativeProjectScreen()),
          );
          if (ok == true && mounted) _load();
        },
        icon: const Icon(Icons.add),
        label: Text(context.t('creativeProjectNew')),
        backgroundColor: AppColors.primary,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height * 0.5,
                        child: Center(
                          child: Text(
                            context.t('creativeProjectsEmpty'),
                            style: TextStyle(color: Theme.of(context).hintColor),
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(UiConstants.pagePadding),
                    itemCount: _items.length,
                    itemBuilder: (_, i) {
                      final p = _items[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(borderRadius: UiConstants.brM),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          title: Text(p.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            '${p.artworkCount} ${context.t('creativeProjectArtworks')}',
                            style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CreativeProjectDetailScreen(projectId: p.id),
                              ),
                            );
                            if (mounted) _load();
                          },
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
