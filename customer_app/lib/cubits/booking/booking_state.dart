class BookingState {
  final bool isSubmitting;
  final bool isBookingSuccessful;
  final String? errorMessage;

  const BookingState({
    this.isSubmitting = false,
    this.isBookingSuccessful = false,
    this.errorMessage,
  });

  factory BookingState.initial() {
    return const BookingState();
  }

  BookingState copyWith({
    bool? isSubmitting,
    bool? isBookingSuccessful,
    String? errorMessage,
    bool resetErrorMessage = false,
  }) {
    return BookingState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isBookingSuccessful:
          isBookingSuccessful ?? this.isBookingSuccessful,
      errorMessage: resetErrorMessage ? null : errorMessage ?? this.errorMessage,
    );
  }
}