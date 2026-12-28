import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../repository/home_repository.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final HomeRepository _repository;
  String? _loadedUid;

  HomeBloc({required this._repository}) : super(const HomeState()) {
    on<HomeStarted>(_onStarted);
    on<HomeRefreshed>(_onRefreshed);
    on<HomeTabChanged>(_onTabChanged);
    on<HomeMissionActionPressed>(_onMissionActionPressed);
    on<HomeNotificationsCleared>(_onNotificationsCleared);
  }

  String? get _currentUid {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  Future<void> _onStarted(
      HomeStarted event,
      Emitter<HomeState> emit,
      ) async {
    final currentUid = _currentUid;
    if (state.status == HomeStatus.loading) {
      return;
    }
    if (state.status == HomeStatus.loaded && _loadedUid == currentUid) {
      return;
    }
    emit(state.copyWith(status: HomeStatus.loading));
    await _loadData(emit);
  }

  Future<void> _onRefreshed(
      HomeRefreshed event,
      Emitter<HomeState> emit,
      ) async {
    await _loadData(emit);
  }

  void _onTabChanged(
      HomeTabChanged event,
      Emitter<HomeState> emit,
      ) {
    if (event.index == state.selectedTabIndex) return;
    emit(state.copyWith(selectedTabIndex: event.index));
  }

  Future<void> _loadData(Emitter<HomeState> emit) async {
    try {
      final data = await _repository.fetchHomeData();
      _loadedUid = _currentUid;
      emit(
        state.copyWith(
          status: HomeStatus.loaded,
          data: data,
          errorMessage: null,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: HomeStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onMissionActionPressed(
      HomeMissionActionPressed event,
      Emitter<HomeState> emit,
      ) async {
    final currentData = state.data;
    if (currentData == null) return;

    final updated = await _repository.completeMission(
      currentData: currentData,
      missionId: event.missionId,
    );
    emit(state.copyWith(data: updated));
  }

  void _onNotificationsCleared(
      HomeNotificationsCleared event,
      Emitter<HomeState> emit,
      ) {
    final currentData = state.data;
    if (currentData == null || !currentData.stats.hasUnreadNotifications) {
      return;
    }

    emit(
      state.copyWith(
        data: currentData.copyWith(
          stats: currentData.stats.copyWith(hasUnreadNotifications: false),
        ),
      ),
    );
  }
}