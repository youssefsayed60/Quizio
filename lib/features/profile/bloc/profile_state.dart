import 'package:equatable/equatable.dart';
import '../models/user_profile_model.dart';

enum ProfileStatus {
  initial,
  loading,
  loaded,
  error,
  signedOut,
  accountDeleted,
}

class ProfileState extends Equatable {
  final ProfileStatus status;
  final UserProfileModel? profile;
  final String? errorMessage;
  final bool isDeletingAccount;

  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile,
    this.errorMessage,
    this.isDeletingAccount = false,
  });

  ProfileState copyWith({
    ProfileStatus? status,
    UserProfileModel? profile,
    String? errorMessage,
    bool? isDeletingAccount,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      errorMessage: errorMessage,
      isDeletingAccount: isDeletingAccount ?? this.isDeletingAccount,
    );
  }

  @override
  List<Object?> get props =>
      [status, profile, errorMessage, isDeletingAccount];
}
