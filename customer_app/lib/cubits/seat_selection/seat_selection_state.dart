import 'dart:typed_data';
import '../../models/held_seats.dart';
import '../../models/show.dart';
import '../../models/time_slot.dart';

// Single state class containing properties (same style as ChatState / AuthState)
class SeatSelectionState {
  final String? userId;
  final bool isLoading; // loading the show details
  final bool slotsLoaded; // first snapshot of the time slots received
  final bool isSubmitting; // confirming a booking
  final ShowModel? show;
  final Uint8List? imageBytes;
  final List<TimeSlotModel> slots;
  final String? selectedSlotId;
  final int tick; // changes every few seconds so expired holds disappear
  final String? errorMessage;
  final String? successMessage;

  const SeatSelectionState({
    this.userId,
    this.isLoading = false,
    this.slotsLoaded = false,
    this.isSubmitting = false,
    this.show,
    this.imageBytes,
    this.slots = const [],
    this.selectedSlotId,
    this.tick = 0,
    this.errorMessage,
    this.successMessage,
  });

  TimeSlotModel? get selectedSlot {
    for (final s in slots) {
      if (s.id == selectedSlotId) return s;
    }
    return null;
  }

  // ---------- Seat data of the selected slot (built on the SeatHold model) ----------

  /// Seats booked by anyone (grey).
  Set<int> get bookedSeats =>
      Set<int>.from(selectedSlot?.bookedSeats ?? const <int>[]);

  /// Holds that have not expired yet (SeatHold.isActive).
  List<SeatHold> get activeHolds {
    final slot = selectedSlot;
    if (slot == null) return const [];
    final now = DateTime.now();
    return slot.heldSeats.where((h) => h.isActive(now)).toList();
  }

  /// Active holds owned by the current customer.
  List<SeatHold> get myHolds =>
      activeHolds.where((h) => h.heldBy == userId).toList();

  /// Active holds owned by other customers.
  List<SeatHold> get othersHolds =>
      activeHolds.where((h) => h.heldBy != userId).toList();

  /// Seats the current customer is holding right now (green).
  Set<int> get mySeats => myHolds.map((h) => h.seatNumber).toSet();

  /// Seats held by other customers right now (orange).
  Set<int> get othersSeats => othersHolds.map((h) => h.seatNumber).toSet();

  /// When the customer's earliest hold runs out (SeatHold.holdExpiresAt).
  DateTime? get myHoldExpiresAt {
    final holds = myHolds;
    if (holds.isEmpty) return null;
    return holds
        .map((h) => h.holdExpiresAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  }

  /// Time left before the customer's earliest hold expires.
  Duration? get myHoldTimeLeft => myHoldExpiresAt?.difference(DateTime.now());

  SeatSelectionState copyWith({
    bool? isLoading,
    bool? slotsLoaded,
    bool? isSubmitting,
    ShowModel? show,
    Uint8List? imageBytes,
    List<TimeSlotModel>? slots,
    String? selectedSlotId,
    int? tick,
    String? errorMessage,
    String? successMessage,
    bool clearMessages = false,
  }) {
    return SeatSelectionState(
      userId: userId,
      isLoading: isLoading ?? this.isLoading,
      slotsLoaded: slotsLoaded ?? this.slotsLoaded,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      show: show ?? this.show,
      imageBytes: imageBytes ?? this.imageBytes,
      slots: slots ?? this.slots,
      selectedSlotId: selectedSlotId ?? this.selectedSlotId,
      tick: tick ?? this.tick,
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      successMessage:
      clearMessages ? null : (successMessage ?? this.successMessage),
    );
  }
}
