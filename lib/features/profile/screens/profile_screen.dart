import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:quizio/core/widgets/app_dialogs.dart';
import 'package:quizio/core/widgets/app_top_bar.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/state/app_settings_cubit.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_colors.dart';

import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import '../models/user_profile_model.dart';
import '../widgets/achievements_section.dart';
import '../widgets/edit_profile_bottom_sheet.dart';
import '../widgets/mastery_ranking_section.dart';
import '../widgets/preferences_systems_section.dart';
import '../widgets/profile_header_card.dart';
import '../widgets/profile_motion.dart';
import '../widgets/recent_battles_section.dart';

class ProfileScreen extends StatelessWidget {
  final ProfileBloc? bloc;
  final String? userId;

  const ProfileScreen({
    super.key,
    this.bloc,
    this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ProfileBloc>(
      create: (_) =>
      (bloc ?? getIt<ProfileBloc>())
        ..add(ProfileStarted(userId: userId)),
      child: _ProfileView(userId: userId),
    );
  }
}

class _ProfileView extends StatelessWidget {
  final String? userId;

  const _ProfileView({this.userId});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (state.status == ProfileStatus.signedOut) {
          _showSnackBar(
            context,
            LocaleKeys.signedOutMessage.tr(
              namedArgs: {'app': AppConstants.appName},
            ),
          );

          AppRouter.goToAuth(context);
        }

        if (state.status == ProfileStatus.accountDeleted) {
          _showSnackBar(
            context,
            'Your account has been deleted successfully.',
          );

          AppRouter.goToAuth(context);
        }

        // Display errors from profile updates or account deletion.
        if (state.errorMessage != null &&
            state.status == ProfileStatus.loaded) {
          _showSnackBar(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        return ColoredBox(
          color: AppColors.background,
          child: switch (state.status) {
            ProfileStatus.initial ||
            ProfileStatus.loading =>
            const ProfileShimmer(),

            ProfileStatus.error => _ProfileErrorView(
              onRetry: () {
                context.read<ProfileBloc>().add(
                  ProfileStarted(userId: userId),
                );
              },
            ),

            ProfileStatus.loaded ||
            ProfileStatus.signedOut =>
            state.profile == null
                ? const SizedBox.shrink()
                : _ProfileLoadedBody(
              profile: state.profile!,
              userId: userId,
            ),

            ProfileStatus.accountDeleted =>
            const SizedBox.shrink(),
          },
        );
      },
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.surface,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

class _ProfileLoadedBody extends StatelessWidget {
  final UserProfileModel profile;
  final String? userId;

  const _ProfileLoadedBody({
    required this.profile,
    this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ProfileBloc>();

    return Column(
      children: [
        AppTopBar(),
        Expanded(
          child: RefreshIndicator(
            color: AppColors.primaryLight,
            backgroundColor: AppColors.surface,
            onRefresh: () async {
              bloc.add(ProfileRefreshed(userId: userId));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppConstants.horizontalPadding.w,
                8.h,
                AppConstants.horizontalPadding.w,
                28.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FadeSlideIn(
                    index: 0,
                    child: ProfileHeaderCard(
                      profile: profile,
                      onEditTap: () {
                        _openEditProfile(context, profile, bloc);
                      },
                    ),
                  ),

                  SizedBox(height: AppConstants.sectionSpacing.h),

                  FadeSlideIn(
                    index: 1,
                    child: MasteryRankingSection(profile: profile),
                  ),

                  SizedBox(height: AppConstants.sectionSpacing.h),

                  FadeSlideIn(
                    index: 2,
                    child: AchievementsSection(
                      profile: profile,
                      onViewAllTap: () {
                        _showSnackBar(
                          context,
                          LocaleKeys.comingSoon.tr(
                            namedArgs: {
                              'feature': LocaleKeys.achievements.tr(),
                            },
                          ),
                        );
                      },
                    ),
                  ),

                  SizedBox(height: AppConstants.sectionSpacing.h),

                  FadeSlideIn(
                    index: 3,
                    child: RecentBattlesSection(
                      battles: profile.recentBattles,
                    ),
                  ),

                  SizedBox(height: AppConstants.sectionSpacing.h),

                  FadeSlideIn(
                    index: 4,
                    child: PreferencesSystemsSection(
                      profile: profile,

                      onLanguageChanged: (langCode) {
                        context.setLocale(Locale(langCode));
                        bloc.add(ProfileLanguageChanged(langCode));
                      },

                      onThemeToggled: (isDark) {
                        getIt<AppSettingsCubit>().setDarkTheme(isDark);
                        bloc.add(ProfileThemeModeToggled(isDark));
                      },

                      onPushAlertsToggled: (enabled) {
                        bloc.add(ProfilePushAlertsToggled(enabled));
                      },

                      onSignOutTap: () {
                        _showSignOutConfirmation(context, bloc);
                      },

                      // Delete account.
                      onDeleteAccountTap: () {
                        _showDeleteAccountConfirmation(context, bloc);
                      },

                      // Show loading state on the delete account tile.
                      isDeletingAccount: context.select(
                            (ProfileBloc bloc) =>
                                bloc.state.isDeletingAccount,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Sign out confirmation.
  Future<void> _showSignOutConfirmation(
    BuildContext context,
    ProfileBloc bloc,
  ) async {
    final confirmed = await AppDialogs.showConfirm(
      context,
      title: LocaleKeys.signOutFromApp.tr(
        namedArgs: {'app': AppConstants.appName},
      ),
      message: 'Are you sure you want to sign out from your account?',
      confirmLabel: 'Sign Out',
      cancelLabel: LocaleKeys.cancel.tr(),
      icon: Icons.logout_rounded,
      isDestructive: true,
    );
    if (confirmed) {
      bloc.add(const ProfileSignOutRequested());
    }
  }

  // Delete account confirmation.
  Future<void> _showDeleteAccountConfirmation(
    BuildContext context,
    ProfileBloc bloc,
  ) async {
    final confirmed = await AppDialogs.showConfirm(
      context,
      title: 'Delete account?',
      message:
          'Are you sure you want to permanently delete your account? '
          'This action cannot be undone.',
      confirmLabel: 'Delete account',
      cancelLabel: LocaleKeys.cancel.tr(),
      icon: Icons.warning_amber_rounded,
      isDestructive: true,
    );
    if (confirmed) {
      bloc.add(const ProfileDeleteAccountRequested());
    }
  }

  // Edit profile, including profile photo.
  void _openEditProfile(
      BuildContext context,
      UserProfileModel profile,
      ProfileBloc bloc,
      ) {
    EditProfileBottomSheet.show(
      context,
      profile: profile,
      onSave: ({
        required String displayName,
        required String username,
        required String academicTrack,
        required String bio,
        String? photoDataUrl,
        bool clearPhotoUrl = false,
      }) async {
        bloc.add(
          ProfileUpdated(
            displayName: displayName,
            username: username,
            academicTrack: academicTrack,
            bio: bio,
            photoDataUrl: photoDataUrl,
            clearPhotoUrl: clearPhotoUrl,
          ),
        );

        _showSnackBar(
          context,
          LocaleKeys.profileUpdated.tr(),
        );
      },
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.surface,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}

class _ProfileErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ProfileErrorView({
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 42.sp,
              color: AppColors.error,
            ),
            SizedBox(height: 12.h),
            Text(
              LocaleKeys.profileLoadError.tr(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            SizedBox(height: 16.h),
            ElevatedButton(
              onPressed: onRetry,
              child: Text(LocaleKeys.retry.tr()),
            ),
          ],
        ),
      ),
    );
  }
}