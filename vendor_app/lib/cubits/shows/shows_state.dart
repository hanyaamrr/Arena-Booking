import '../../models/show_model.dart';

/// Immutable state for [ShowsCubit].
class ShowsState {
  final List<ShowModel> shows;
  final bool isLoading;
  final bool isSubmitting;
  final String? errorMessage;

  const ShowsState({
    this.shows = const [],
    this.isLoading = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  ShowsState copyWith({
    List<ShowModel>? shows,
    bool? isLoading,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ShowsState(
      shows: shows ?? this.shows,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
