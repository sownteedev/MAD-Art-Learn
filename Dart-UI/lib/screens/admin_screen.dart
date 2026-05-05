import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/content_service.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final users = await ContentService.adminListUsers();
    if (!mounted) return;
    setState(() {
      _users = users;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Admin', style: GoogleFonts.inter(fontWeight: FontWeight.w700))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                itemCount: _users.length,
                itemBuilder: (context, i) {
                  final u = _users[i];
                  final id = (u['id'] ?? '').toString();
                  final active = u['isActive'] == true;
                  return ListTile(
                    title: Text((u['fullName'] ?? 'Unknown').toString()),
                    subtitle: Text((u['email'] ?? '').toString()),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: active,
                          onChanged: (v) async {
                            await ContentService.adminSetUserActive(id, v);
                            await _load();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () async {
                            await ContentService.adminDeleteUser(id);
                            await _load();
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }
}
