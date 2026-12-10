import 'dart:typed_data';
import '../../models/held_seats.dart';
import '../../models/show.dart';
import '../../models/time_slot.dart';

class SeatSelectionState {
  final String? userId;
  final bool isLoading;
  final bool slotsLoaded;
  final bool isSubmitting;
  final ShowModel? show;
  final Uint8List? imageBytes;
  final List<TimeSlotModel> slots;
  final Map<String, Set<int>> bookedBySlot;
  final String? selectedSlotId;
  final int tick;
  final String? errorMessage;
  final String? successMessage;
  final List<SeatHold> heldSeats;

  const SeatSelectionState({
    this.userId,
    this.isLoading = false,
    this.slotsLoaded = false,
    this.isSubmitting = false,
    this.show,
    this.imageBytes,
    this.slots = const [],
    this.bookedBySlot = const {},
    this.selectedSlotId,
    this.tick = 0,
    this.errorMessage,
    this.successMessage,
    this.heldSeats = const [],
  });

  TimeSlotModel? get selectedSlot {
    for (final s in slots) {
      if (s.id == selectedSlotId) return s;
    }
    return null;
  }

  // Set<int> get bookedSeats =>
  //     Set<int>.from(selectedSlot?.bookedSeats ?? const <int>[]);
  Set<int> get bookedSeats => bookedBySlot[selectedSlotId] ?? <int>{};

  List<SeatHold> get activeHolds {
    final now = DateTime.now();
    return heldSeats.where((h) => h.isActive(now)).toList();
  }


  List<SeatHold> get myHolds =>
      activeHolds.where((h) => h.heldBy == userId).toList();


  List<SeatHold> get othersHolds =>
      activeHolds.where((h) => h.heldBy != userId).toList();


  Set<int> get mySeats => myHolds.map((h) => h.seatNumber).toSet();


  Set<int> get othersSeats => othersHolds.map((h) => h.seatNumber).toSet();

  DateTime? get myHoldExpiresAt {
    final holds = myHolds;
    if (holds.isEmpty) return null;
    return holds
        .map((h) => h.holdExpiresAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  }


  Duration? get myHoldTimeLeft => myHoldExpiresAt?.difference(DateTime.now());

  SeatSelectionState copyWith({
    bool? isLoading,
    bool? slotsLoaded,
    bool? isSubmitting,
    ShowModel? show,
    Uint8List? imageBytes,
    List<TimeSlotModel>? slots,
    Map<String, Set<int>>? bookedBySlot,
    String? selectedSlotId,
    int? tick,
    String? errorMessage,
    String? successMessage,
    bool clearMessages = false,
    List<SeatHold>? heldSeats,
  }) {
    return SeatSelectionState(
      userId: userId,
      isLoading: isLoading ?? this.isLoading,
      slotsLoaded: slotsLoaded ?? this.slotsLoaded,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      show: show ?? this.show,
      imageBytes: imageBytes ?? this.imageBytes,
      slots: slots ?? this.slots,
      bookedBySlot: bookedBySlot ?? this.bookedBySlot,
      selectedSlotId: selectedSlotId ?? this.selectedSlotId,
      tick: tick ?? this.tick,
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      successMessage:
      clearMessages ? null : (successMessage ?? this.successMessage),
      heldSeats: heldSeats ?? this.heldSeats,
    );
  }
}
