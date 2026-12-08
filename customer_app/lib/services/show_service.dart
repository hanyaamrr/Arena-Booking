import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/show.dart';

class ShowService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String showsCollection = 'shows';
  static const String createdAtField = 'createdAt';

  Stream<List<ShowModel>> getLatestShows({int limit = 20}) {
    return _db
        .collection(showsCollection)
        .orderBy(createdAtField, descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ShowModel.fromDoc(doc)).toList();
    });
  }

  List<ShowModel> searchByTitle(List<ShowModel> shows, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return shows;
    return shows
        .where((show) => show.title.toLowerCase().contains(q))
        .toList();
  }
}