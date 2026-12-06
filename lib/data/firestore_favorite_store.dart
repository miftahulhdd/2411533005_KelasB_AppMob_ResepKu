import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:resepku/data/favorite_database.dart';
import 'package:resepku/models/favorite.dart';

/// Implementasi FavoriteStore dengan Cloud Firestore.
/// Data disimpan di users/{uid}/favorites/{recipeId}, sehingga
/// favorit mengikuti akun, bukan HP.
class FirestoreFavoriteStore implements FavoriteStore {
  FirestoreFavoriteStore({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  /// Koleksi favorit milik user yang sedang login (null = belum login).
  CollectionReference<Map<String, dynamic>>? get _favorites {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid).collection('favorites');
  }

  @override
  Future<List<Favorite>> getAll() async {
    final col = _favorites;
    if (col == null) return [];

    final snapshot = await col.orderBy('saved_at', descending: true).get();
    return snapshot.docs.map((doc) => Favorite.fromMap(doc.data())).toList();
  }

  @override
  Future<void> insert(Favorite favorite) async {
    await _favorites?.doc('${favorite.recipe.id}').set(favorite.toMap());
  }

  @override
  Future<void> updateNote(int id, String note) async {
    await _favorites?.doc('$id').update({'note': note});
  }

  @override
  Future<void> delete(int id) async {
    await _favorites?.doc('$id').delete();
  }

  @override
  Future<void> deleteAll() async {
    final col = _favorites;
    if (col == null) return;

    final snapshot = await col.get();
    final batch = _db.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  @override
  Future<void> incrementCooked(int id) async {
    await _favorites?.doc('$id').update({
      'cooked_count': FieldValue.increment(1),
    });
  }
}
