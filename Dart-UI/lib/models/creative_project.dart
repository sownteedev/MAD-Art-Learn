import 'artwork.dart';

class CreativeProjectSummary {
  final String id;
  final String title;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int artworkCount;

  CreativeProjectSummary({
    required this.id,
    required this.title,
    this.description,
    required this.createdAt,
    required this.updatedAt,
    this.artworkCount = 0,
  });

  factory CreativeProjectSummary.fromJson(Map<String, dynamic> j) {
    return CreativeProjectSummary(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      description: j['description']?.toString(),
      createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()) ?? DateTime.now(),
      updatedAt: DateTime.tryParse((j['updatedAt'] ?? '').toString()) ?? DateTime.now(),
      artworkCount: _toInt(j['artworkCount']),
    );
  }
}

class CreativeProjectDetail {
  final String id;
  final String title;
  final String? description;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<Artwork> artworks;

  CreativeProjectDetail({
    required this.id,
    required this.title,
    this.description,
    required this.createdAt,
    required this.updatedAt,
    required this.artworks,
  });

  factory CreativeProjectDetail.fromJson(Map<String, dynamic> j) {
    final raw = j['artworks'];
    final list = <Artwork>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          list.add(Artwork.fromApiJson(Map<String, dynamic>.from(e)));
        }
      }
    }
    return CreativeProjectDetail(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      description: j['description']?.toString(),
      createdAt: DateTime.tryParse((j['createdAt'] ?? '').toString()) ?? DateTime.now(),
      updatedAt: DateTime.tryParse((j['updatedAt'] ?? '').toString()) ?? DateTime.now(),
      artworks: list,
    );
  }
}

int _toInt(dynamic v) {
  if (v is int) return v;
  return int.tryParse('$v') ?? 0;
}
