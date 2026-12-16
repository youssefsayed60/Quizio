import 'package:get_it/get_it.dart';
import '../../features/home/bloc/home_bloc.dart';
import '../../features/home/repository/home_repository.dart';
import '../../features/profile/bloc/profile_bloc.dart';
import '../../features/profile/repository/profile_repository.dart';

final GetIt getIt = GetIt.instance;

void setupServiceLocator() {
  if (!getIt.isRegistered<HomeRepository>()) {
    getIt.registerLazySingleton<HomeRepository>(
      () => FirestoreHomeRepository(),
    );
  }

  if (!getIt.isRegistered<HomeBloc>()) {
    getIt.registerFactory<HomeBloc>(
      () => HomeBloc(repository: getIt<HomeRepository>()),
    );
  }

  if (!getIt.isRegistered<ProfileRepository>()) {
    getIt.registerLazySingleton<ProfileRepository>(
      () => FirestoreProfileRepository(),
    );
  }

  if (!getIt.isRegistered<ProfileBloc>()) {
    getIt.registerFactory<ProfileBloc>(
      () => ProfileBloc(repository: getIt<ProfileRepository>()),
    );
  }
}
