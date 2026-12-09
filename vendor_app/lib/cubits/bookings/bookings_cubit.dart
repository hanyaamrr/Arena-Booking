import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/booking_model.dart';
import '../../services/booking_service.dart';
import 'bookings_state.dart';

class BookingsCubit extends Cubit<BookingsState> {
  final BookingService _bookingService;

  StreamSubscription<List<BookingModel>>? _bookingSubscription;

  BookingsCubit(this._bookingService) : super(const BookingsState());

  void listenToSessionBookings({
    required String showId,
    required String slotId,
    }) {
        _bookingSubscription?.cancel();

        emit(state.copyWith(isLoading: true, clearError: true));

        _bookingSubscription = _bookingService
            .getBookingsForSession(
                showId: showId, 
                slotId: slotId,
            )
            .listen(
                (bookings) {
                    emit(state.copyWith(
                        bookings: bookings,
                        isLoading: false,
                        clearError: true,
                    ));
                },
                onError: (Object error) {
                    emit(state.copyWith(
                        isLoading: false,
                        errorMessage: error.toString(),
                    ));
                },
            );
        }
  
    @override
    Future<void> close() {
         _bookingSubscription?.cancel();
         return super.close();
    }
}