import 'package:equatable/equatable.dart';
import '../models/user_profile_model.dart';

enum ProfileStatus { initial, loading, loaded, error, signedOut }

class ProfileState extends Equatable {
  final ProfileStatus status;
  final UserProfileModel? profile;
  final String? errorMessage;

  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile,
    this.errorMessage,
  });

  ProfileState copyWith({
    ProfileStatus? status,
    UserProfileModel? profile,
    String? errorMessage,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, profile, errorMessage];
}
