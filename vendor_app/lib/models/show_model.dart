import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a single daily session time slot for a show.
class TimeSlotModel {
  final String id;
  final String time;
  final int totalSeats;
  final List<int> bookedSeats;

  const TimeSlotModel({
    required this.id,
    required this.time,
    this.totalSeats = ShowModel.defaultTotalSeats,
    this.bookedSeats = const [],
  });

  factory TimeSlotModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return TimeSlotModel.fromMap(doc.id, data);
  }

  factory TimeSlotModel.fromMap(String id, Map<String, dynamic> map) {
    final rawSeats = map['bookedSeats'] as List<dynamic>? ?? const [];
    return TimeSlotModel(
      id: id,
      time: map['time'] as String? ?? '',
      totalSeats:
          (map['totalSeats'] as num?)?.toInt() ?? ShowModel.defaultTotalSeats,
      bookedSeats: rawSeats.map((e) => (e as num).toInt()).toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'time': time,
      'totalSeats': totalSeats,
      'bookedSeats': bookedSeats,
    };
  }

  TimeSlotModel copyWith({
    String? id,
    String? time,
    int? totalSeats,
    List<int>? bookedSeats,
  }) {
    return TimeSlotModel(
      id: id ?? this.id,
      time: time ?? this.time,
      totalSeats: totalSeats ?? this.totalSeats,
      bookedSeats: bookedSeats ?? this.bookedSeats,
    );
  }
}

/// Represents a stadium/arena show or tournament managed by a vendor.
class ShowModel {
  static const int defaultTotalSeats = 47;
  static const int maxTimeSlots = 5;

  final String id;
  final String title;
  final String description;
  final String imageBase64;
  final DateTime showDate;
  final List<TimeSlotModel> timeSlots;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ShowModel({
    required this.id,
    required this.title,
    required this.description,
    required this.imageBase64,
    required this.showDate,
    this.timeSlots = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory ShowModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return ShowModel.fromMap(doc.id, data);
  }

  factory ShowModel.fromMap(String id, Map<String, dynamic> map) {
    return ShowModel(
      id: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      imageBase64: map['imageBase64'] as String? ?? '',
      showDate: _parseDateTime(map['showDate']) ?? DateTime.now(),
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
    );
  }

  /// Serializes only show-level metadata; timeSlots live in a subcollection.
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'imageBase64': imageBase64,
      'showDate': Timestamp.fromDate(showDate),
    };
  }

  ShowModel copyWith({
    String? id,
    String? title,
    String? description,
    String? imageBase64,
    DateTime? showDate,
    List<TimeSlotModel>? timeSlots,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShowModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageBase64: imageBase64 ?? this.imageBase64,
      showDate: showDate ?? this.showDate,
      timeSlots: timeSlots ?? this.timeSlots,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
