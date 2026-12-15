import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/show.dart';

class ShowService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String showsCollection = 'shows';
  static const String createdAtField = 'createdAt';
  final Map<String, ShowModel> _showsCache = {};


  Stream<List<ShowModel>> getLatestShows() {
    return _db.collection('shows')
        .orderBy(createdAtField, descending: true)
        .snapshots()
        .map((snapshot) {
          for (final change in snapshot.docChanges) {
            final showId = change.doc.id;

            if (change.type == DocumentChangeType.removed) {
              _showsCache.remove(showId);
            } else {
              _showsCache[showId] = ShowModel.fromDoc(change.doc);
            }
          }

          final shows = _showsCache.values.toList()..sort((a,b){
            return b.showDate.compareTo(a.showDate);
          });
          return shows;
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