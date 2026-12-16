import 'package:equatable/equatable.dart';
import '../models/home_data_model.dart';

enum HomeStatus { initial, loading, loaded, error }

class HomeState extends Equatable {
  final HomeStatus status;
  final HomeDataModel? data;
  final int selectedTabIndex;
  final String? errorMessage;

  const HomeState({
    this.status = HomeStatus.initial,
    this.data,
    this.selectedTabIndex = 0,
    this.errorMessage,
  });

  HomeState copyWith({
    HomeStatus? status,
    HomeDataModel? data,
    int? selectedTabIndex,
    String? errorMessage,
  }) {
    return HomeState(
      status: status ?? this.status,
      data: data ?? this.data,
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        data,
        selectedTabIndex,
        errorMessage,
      ];
}
