import 'package:cloud_firestore/cloud_firestore.dart';

class ShowModel {
  static const int defaultTotalSeats = 47;

  final String id;
  final String title;
  final String description;
  final String imageBase64;
  final DateTime showDate;

  ShowModel({
    required this.id,
    required this.title,
    required this.description,
    required this.imageBase64,
    required this.showDate,
  });

  factory ShowModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return ShowModel(
      id: doc.id,
      title: d['title'] ?? '',
      description: d['description'] ?? '',
      imageBase64: d['imageBase64'] ?? '',
      showDate: (d['showDate'] as Timestamp).toDate(),
    );
  }
}
