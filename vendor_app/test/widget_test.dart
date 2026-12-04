import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/cubits/shows/shows_state.dart';
import 'package:vendor_app/models/show_model.dart';

void main() {
  group('ShowModel', () {
    test('toMap and fromMap round-trip preserves imageBase64 and excludes timeSlots', () {
      final date = DateTime(2026, 12, 15);
      final show = ShowModel(
        id: 'show_1',
        title: 'Winter Stunt Show',
        description: 'Live arena stunt event',
        imageBase64: 'AQIDBA==',
        showDate: date,
        timeSlots: const [
          TimeSlotModel(
            id: 'slot_1',
            time: '10:00 AM Matinee',
            bookedSeats: [1, 2],
          ),
        ],
      );

      final map = show.toMap();
      expect(map.containsKey('timeSlots'), isFalse);
      expect(map['imageBase64'], 'AQIDBA==');

      final decoded = ShowModel.fromMap('show_1', map);
      expect(decoded.id, 'show_1');
      expect(decoded.title, 'Winter Stunt Show');
      expect(decoded.description, 'Live arena stunt event');
      expect(decoded.imageBase64, 'AQIDBA==');
      expect(decoded.showDate, date);
      expect(decoded.timeSlots, isEmpty);
    });
  });

  group('TimeSlotModel', () {
    test('toMap and fromMap round-trip preserves time, totalSeats, and bookedSeats', () {
      const slot = TimeSlotModel(
        id: 'slot_1',
        time: '2:00 PM Afternoon',
        bookedSeats: [3, 14, 47],
      );

      final map = slot.toMap();
      expect(map['time'], '2:00 PM Afternoon');
      expect(map['totalSeats'], 47);
      expect(map['bookedSeats'], [3, 14, 47]);

      final decoded = TimeSlotModel.fromMap('slot_1', map);
      expect(decoded.id, 'slot_1');
      expect(decoded.time, '2:00 PM Afternoon');
      expect(decoded.totalSeats, 47);
      expect(decoded.bookedSeats, [3, 14, 47]);
    });
  });

  group('ShowsState', () {
    test('copyWith clears errorMessage when clearError is true', () {
      const initial = ShowsState(
        isLoading: false,
        isSubmitting: true,
        errorMessage: 'Something went wrong',
      );

      final cleared = initial.copyWith(
        isSubmitting: false,
        clearError: true,
      );

      expect(cleared.isSubmitting, isFalse);
      expect(cleared.errorMessage, isNull);
    });
  });
}
