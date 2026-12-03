import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/cubits/shows/shows_state.dart';
import 'package:vendor_app/models/show_model.dart';

void main() {
  group('ShowModel', () {
    test('toMap and fromMap round-trip preserves fields and default seats', () {
      final date = DateTime(2026, 12, 15);
      final show = ShowModel(
        id: 'show_1',
        title: 'Winter Stunt Show',
        description: 'Live arena stunt event',
        imageUrl: 'https://example.com/poster.jpg',
        imagePath: 'shows/show_1.jpg',
        showDate: date,
        timeSlots: const [
          TimeSlotModel(id: 'slot_1', label: '10:00 AM Matinee', bookedSeats: [1, 2]),
          TimeSlotModel(id: 'slot_2', label: '2:00 PM Afternoon'),
        ],
      );

      final map = show.toMap();
      final decoded = ShowModel.fromMap('show_1', map);

      expect(decoded.id, 'show_1');
      expect(decoded.title, 'Winter Stunt Show');
      expect(decoded.description, 'Live arena stunt event');
      expect(decoded.imageUrl, 'https://example.com/poster.jpg');
      expect(decoded.imagePath, 'shows/show_1.jpg');
      expect(decoded.totalSeats, 47);
      expect(decoded.showDate, date);
      expect(decoded.timeSlots.length, 2);
      expect(decoded.timeSlots.first.bookedSeats, [1, 2]);
      expect(decoded.timeSlots.last.bookedSeats, isEmpty);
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
