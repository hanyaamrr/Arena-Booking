import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a single daily session time slot for a show.
class TimeSlotModel {
  final String id;
  final String label;
  final List<int> bookedSeats;

  const TimeSlotModel({
    required this.id,
    required this.label,
    this.bookedSeats = const [],
  });

  factory TimeSlotModel.fromMap(Map<String, dynamic> map) {
    final rawSeats = map['bookedSeats'] as List<dynamic>? ?? const [];
    return TimeSlotModel(
      id: map['id'] as String? ?? '',
      label: map['label'] as String? ?? '',
      bookedSeats: rawSeats.map((e) => (e as num).toInt()).toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'bookedSeats': bookedSeats,
    };
  }

  TimeSlotModel copyWith({
    String? id,
    String? label,
    List<int>? bookedSeats,
  }) {
    return TimeSlotModel(
      id: id ?? this.id,
      label: label ?? this.label,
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
  final String imageUrl;
  final String imagePath;
  final DateTime showDate;
  final int totalSeats;
  final List<TimeSlotModel> timeSlots;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ShowModel({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.imagePath,
    required this.showDate,
    this.totalSeats = defaultTotalSeats,
    required this.timeSlots,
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
    final rawSlots = map['timeSlots'] as List<dynamic>? ?? const [];
    return ShowModel(
      id: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      imagePath: map['imagePath'] as String? ?? '',
      showDate: _parseDateTime(map['showDate']) ?? DateTime.now(),
      totalSeats: (map['totalSeats'] as num?)?.toInt() ?? defaultTotalSeats,
      timeSlots: rawSlots
          .whereType<Map<String, dynamic>>()
          .map(TimeSlotModel.fromMap)
          .toList(),
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'imagePath': imagePath,
      'showDate': Timestamp.fromDate(showDate),
      'totalSeats': totalSeats,
      'timeSlots': timeSlots.map((slot) => slot.toMap()).toList(),
    };
  }

  ShowModel copyWith({
    String? id,
    String? title,
    String? description,
    String? imageUrl,
    String? imagePath,
    DateTime? showDate,
    int? totalSeats,
    List<TimeSlotModel>? timeSlots,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShowModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      imagePath: imagePath ?? this.imagePath,
      showDate: showDate ?? this.showDate,
      totalSeats: totalSeats ?? this.totalSeats,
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
