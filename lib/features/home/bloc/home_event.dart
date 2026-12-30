import 'package:equatable/equatable.dart';

sealed class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

final class HomeStarted extends HomeEvent {
  const HomeStarted();
}

final class HomeRefreshed extends HomeEvent {
  const HomeRefreshed();
}

final class HomeTabChanged extends HomeEvent {
  final int index;

  const HomeTabChanged(this.index);

  @override
  List<Object?> get props => [index];
}

final class HomeMissionActionPressed extends HomeEvent {
  final String missionId;

  const HomeMissionActionPressed(this.missionId);

  @override
  List<Object?> get props => [missionId];
}

final class HomeNotificationsCleared extends HomeEvent {
  const HomeNotificationsCleared();
}
