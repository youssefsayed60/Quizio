import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/community_repository.dart';
import 'community_event.dart';
import 'community_state.dart';

class CommunityBloc extends Bloc<CommunityEvent, CommunityState> {
  final CommunityRepository _repository;
  String? _loadedUid;

  CommunityBloc({required this._repository}) : super(const CommunityState()) {
    on<CommunityStarted>(_onStarted);
    on<CommunityRefreshed>(_onRefreshed);
    on<CommunitySearchChanged>(_onSearchChanged);
    on<CommunityDifficultyFilterChanged>(_onDifficultyFilterChanged);
  }

  String? get _currentUid {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  Future<void> _onStarted(
    CommunityStarted event,
    Emitter<CommunityState> emit,
  ) async {
    final currentUid = _currentUid;
    if (state.status == CommunityStatus.loading) return;
    if (state.status == CommunityStatus.loaded && _loadedUid == currentUid) {
      return;
    }
    emit(state.copyWith(status: CommunityStatus.loading, clearError: true));
    await _load(emit);
  }

  Future<void> _onRefreshed(
    CommunityRefreshed event,
    Emitter<CommunityState> emit,
  ) async {
    if (state.status == CommunityStatus.initial) {
      emit(state.copyWith(status: CommunityStatus.loading, clearError: true));
    }
    await _load(emit);
  }

  Future<void> _load(Emitter<CommunityState> emit) async {
    try {
      final result = await _repository.fetchCommunityQuizzes();
      _loadedUid = result.profile.uid;
      emit(
        state.copyWith(
          status: CommunityStatus.loaded,
          profile: result.profile,
          quizzes: result.quizzes,
          isProfileIncomplete: result.isProfileIncomplete,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: CommunityStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  void _onSearchChanged(
    CommunitySearchChanged event,
    Emitter<CommunityState> emit,
  ) {
    emit(state.copyWith(searchQuery: event.query));
  }

  void _onDifficultyFilterChanged(
    CommunityDifficultyFilterChanged event,
    Emitter<CommunityState> emit,
  ) {
    emit(
      state.copyWith(
        selectedDifficulty: event.difficulty,
        clearDifficultyFilter: event.difficulty == null,
      ),
    );
  }
}
