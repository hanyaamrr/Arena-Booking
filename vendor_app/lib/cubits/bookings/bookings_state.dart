import '../../models/booking_model.dart';

class BookingsState {
  final List<BookingModel> bookings;
  final bool isLoading;
  final String? errorMessage;

  const BookingsState({
    this.bookings = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  BookingsState copyWith({
    List<BookingModel>? bookings,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BookingsState(
      bookings: bookings ?? this.bookings,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}