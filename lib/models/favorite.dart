import 'dart:convert';

import 'package:resepku/models/recipe.dart';

/// Satu resep favorit beserta data milik pengguna:
/// catatan, waktu disimpan, dan jumlah sudah dimasak.
class Favorite {
  const Favorite({
    required this.recipe,
    required this.savedAt,
    this.note = '',
    this.cookedCount = 0,
  });

  final Recipe recipe;
  final DateTime savedAt;
  final String note;
  final int cookedCount;

  /// Membuat objek Favorite baru dengan nilai yang diperbarui.
  Favorite copyWith({String? note, int? cookedCount}) {
    return Favorite(
      recipe: recipe,
      savedAt: savedAt,
      note: note ?? this.note,
      cookedCount: cookedCount ?? this.cookedCount,
    );
  }

  /// Mengubah objek Favorite menjadi Map untuk SQLite.
  Map<String, Object?> toMap() {
    return {
      'id': recipe.id,
      'name': recipe.name,
      'data': jsonEncode(recipe.toJson()),
      'note': note,
      'saved_at': savedAt.millisecondsSinceEpoch,
      'cooked_count': cookedCount,
    };
  }

  /// Mengubah satu baris tabel SQLite menjadi objek Favorite.
  factory Favorite.fromMap(Map<String, Object?> map) {
    final json = jsonDecode(map['data'] as String);

    return Favorite(
      recipe: Recipe.fromJson(json as Map<String, dynamic>),
      note: map['note'] as String? ?? '',
      savedAt: DateTime.fromMillisecondsSinceEpoch(map['saved_at'] as int),
      cookedCount: map['cooked_count'] as int? ?? 0,
    );
  }
}
