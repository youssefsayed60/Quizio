import 'dart:async';
import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../features/arena/models/battle_models.dart';
import '../../features/arena/repository/arena_repository.dart';
import '../../features/profile/repository/profile_repository.dart';
import '../constants/app_constants.dart';
import '../di/service_locator.dart';
import '../localization/locale_keys.dart';
import '../navigation/app_router.dart';
import '../supabase/supabase_db.dart';
import '../theme/app_colors.dart';

import 'dart:ui' show FontFeature;

import 'package:flutter/services.dart';

/// A shared App Bar / Header component used across Quizio screens.
/// Keeps background color solid [AppColors.background] regardless of scroll.
class AppTopBar extends StatefulWidget implements PreferredSizeWidget {
  final bool showBackButton;
  final VoidCallback? onBackTap;
  final String? title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showProfileAction;

  const AppTopBar({
    super.key,
    this.showBackButton = false,
    this.onBackTap,
    this.title,
    this.subtitle,
    this.actions,
    this.showProfileAction = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  State<AppTopBar> createState() => _AppTopBarState();
}

class _AppTopBarState extends State<AppTopBar> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _BattleInviteOverlayController.instance.ensureStarted(context);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.background,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          border: Border(
            bottom: BorderSide(
              color: AppColors.border.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: AppConstants.horizontalPadding.w,
          vertical: 10.h,
        ),
        child: Row(
          children: [
            if (widget.showBackButton) ...[
              AppBackIconButton(onTap: widget.onBackTap),
              SizedBox(width: 10.w),
            ],
            Container(
              width: 38.w,
              height: 38.w,
              padding: EdgeInsets.all(4.w),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: AppColors.primaryLight.withValues(alpha: 0.35),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7.r),
                child: Image.asset(AppConstants.logoAsset, fit: BoxFit.cover),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.title ?? LocaleKeys.appName.tr(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelLarge?.copyWith(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
                    Text(
                      widget.subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        fontSize: 11.sp,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            ...?widget.actions,
            if (widget.showProfileAction) ...[
              SizedBox(width: 8.w),
              const _ProfileAction(),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileAction extends StatefulWidget {
  const _ProfileAction();

  @override
  State<_ProfileAction> createState() => _ProfileActionState();
}

class _ProfileActionState extends State<_ProfileAction> {
  late final Future<String?> _photoFuture = _loadProfilePhoto();

  Future<String?> _loadProfilePhoto() async {
    try {
      final user = SupabaseDb.currentUser;
      if (user == null) return null;
      final profile = await getIt<ProfileRepository>().fetchUserProfile(
        userId: user.uid,
      );
      return profile.photoUrl ?? SupabaseDb.userPhotoUrl(user);
    } catch (_) {
      try {
        return SupabaseDb.userPhotoUrl();
      } catch (_) {
        return null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.person_outline_rounded,
      color: AppColors.textSecondary,
      size: 21.sp,
    );

    return Semantics(
      button: true,
      label: LocaleKeys.navProfile.tr(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => AppRouter.goToProfile(context),
          child: Container(
            width: 38.w,
            height: 38.w,
            padding: EdgeInsets.all(2.w),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.6),
              ),
            ),
            child: ClipOval(
              child: FutureBuilder<String?>(
                future: _photoFuture,
                builder: (context, snapshot) {
                  final photo = snapshot.data?.trim() ?? '';
                  if (photo.isEmpty) {
                    return ColoredBox(
                      color: AppColors.surface,
                      child: Center(child: fallback),
                    );
                  }

                  if (photo.startsWith('data:image')) {
                    final commaIndex = photo.indexOf(',');
                    if (commaIndex > 0) {
                      try {
                        return Image.memory(
                          base64Decode(photo.substring(commaIndex + 1)),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => fallback,
                        );
                      } catch (_) {}
                    }
                    return ColoredBox(
                      color: AppColors.surface,
                      child: Center(child: fallback),
                    );
                  }

                  return Image.network(
                    photo,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => fallback,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Consistent bordered back button matching Quizio's top bar aesthetic.
class AppBackIconButton extends StatelessWidget {
  final VoidCallback? onTap;

  const AppBackIconButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? () => Navigator.of(context).maybePop(),
      borderRadius: BorderRadius.circular(10.r),
      child: Container(
        padding: EdgeInsets.all(8.w),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.55)),
        ),
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 17.sp,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
// =============================================================================
// Global In-App Battle Invitation Heads-Up Notification Banner (Enhanced)
// =============================================================================


// =============================================================================
// Controller
// =============================================================================

class _BattleInviteOverlayController {
  _BattleInviteOverlayController._();

  static final _BattleInviteOverlayController instance =
  _BattleInviteOverlayController._();

  StreamSubscription<User?>? _authSub;
  StreamSubscription<List<BattleInvitationModel>>? _invitesSub;
  OverlayEntry? _entry;
  OverlayState? _overlayState;
  String? _activeUid;
  bool _started = false;

  final Set<String> _dismissedIds = <String>{};
  final ValueNotifier<List<BattleInvitationModel>> _visibleInvites =
  ValueNotifier<List<BattleInvitationModel>>(<BattleInvitationModel>[]);

  void ensureStarted(BuildContext context) {
    _overlayState =
        AppRouter.navigatorKey.currentState?.overlay ??
            Overlay.maybeOf(context, rootOverlay: true);

    if (_started) {
      if (_visibleInvites.value.isNotEmpty && _entry == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _showEntry());
      }
      return;
    }
    _started = true;

    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      final nextUid = user?.uid;
      if (nextUid == _activeUid) return;
      _activeUid = nextUid;
      _dismissedIds.clear();
      _bindInvitationsStream(nextUid);
    });
  }

  void _bindInvitationsStream(String? uid) {
    _invitesSub?.cancel();
    _invitesSub = null;

    if (uid == null || uid.isEmpty) {
      _visibleInvites.value = const <BattleInvitationModel>[];
      _removeEntry();
      return;
    }

    try {
      _invitesSub = getIt<ArenaRepository>().watchPendingInvitations().listen(
        _handleInvitations,
        onError: (Object error) {
          debugPrint('[INVITE_BANNER] stream error: $error');
        },
      );
    } catch (e) {
      debugPrint('[INVITE_BANNER] failed to watch invitations: $e');
    }
  }

  void _handleInvitations(List<BattleInvitationModel> allInvites) {
    final activeIds = allInvites.map((inv) => inv.id).toSet();
    _dismissedIds.removeWhere((id) => !activeIds.contains(id));

    final visible = allInvites
        .where((inv) => !_dismissedIds.contains(inv.id))
        .toList(growable: false);

    _visibleInvites.value = visible;

    if (visible.isEmpty) {
      _removeEntry();
    } else {
      _showEntry();
    }
  }

  void _showEntry() {
    if (_entry != null) return;
    final overlay =
        AppRouter.navigatorKey.currentState?.overlay ?? _overlayState;
    if (overlay == null || !overlay.mounted) return;

    _entry = OverlayEntry(
      builder: (overlayContext) {
        final topPadding = MediaQuery.paddingOf(overlayContext).top;
        return Positioned(
          top: topPadding + 4.h,
          left: 10.w,
          right: 10.w,
          child: ValueListenableBuilder<List<BattleInvitationModel>>(
            valueListenable: _visibleInvites,
            builder: (context, invites, _) {
              if (invites.isEmpty) return const SizedBox.shrink();
              return _GlobalBattleInviteBanner(
                invitations: invites,
                onDismiss: () {
                  _dismissedIds.addAll(invites.map((inv) => inv.id));
                  _visibleInvites.value = const <BattleInvitationModel>[];
                  _removeEntry();
                },
                onRespond: _respondToInvitation,
              );
            },
          ),
        );
      },
    );

    overlay.insert(_entry!);
  }

  void _removeEntry() {
    _entry?.remove();
    _entry = null;
  }

  Future<void> _respondToInvitation(
      BattleInvitationModel invitation, {
        required bool accept,
      }) async {
    try {
      final room = await getIt<ArenaRepository>().respondToInvitation(
        invitation: invitation,
        accept: accept,
      );

      _dismissedIds.add(invitation.id);
      final remaining = _visibleInvites.value
          .where((inv) => inv.id != invitation.id)
          .toList(growable: false);
      _visibleInvites.value = remaining;
      if (remaining.isEmpty) {
        _removeEntry();
      }

      if (accept && room != null) {
        final nav = AppRouter.navigatorKey.currentState;
        nav?.pushNamed(
          AppRoutes.battleRoom,
          arguments: BattleRoomRouteArgs(battleId: room.id),
        );
      }
    } catch (e) {
      final navContext = AppRouter.navigatorKey.currentContext;
      if (navContext != null && navContext.mounted) {
        ScaffoldMessenger.maybeOf(navContext)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(e.toString().replaceFirst('Exception: ', '')),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
          );
      }
    }
  }
}

// =============================================================================
// Banner Widget
// =============================================================================

class _GlobalBattleInviteBanner extends StatefulWidget {
  final List<BattleInvitationModel> invitations;
  final VoidCallback onDismiss;
  final Future<void> Function(
      BattleInvitationModel invitation, {
      required bool accept,
      }) onRespond;

  const _GlobalBattleInviteBanner({
    required this.invitations,
    required this.onDismiss,
    required this.onRespond,
  });

  @override
  State<_GlobalBattleInviteBanner> createState() =>
      _GlobalBattleInviteBannerState();
}

class _GlobalBattleInviteBannerState extends State<_GlobalBattleInviteBanner>
    with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final AnimationController _pulseController;
  late final AnimationController _snapController;
  late final AnimationController _shimmerController;
  late final AnimationController _glowController;

  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _pulseAnimation;

  late PageController _pageController;
  int _currentPage = 0;

  double _dragOffset = 0.0;
  Animation<double>? _snapAnimation;
  bool _isDismissing = false;
  String? _lastTopInvitationId;
  String? _respondingId;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _lastTopInvitationId =
    widget.invitations.isNotEmpty ? widget.invitations.first.id : null;

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
      reverseDuration: const Duration(milliseconds: 240),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.45),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _slideController,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _slideController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
        reverseCurve: Curves.easeIn,
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _slideController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutBack),
        reverseCurve: Curves.easeIn,
      ),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.16).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..addListener(() {
      final anim = _snapAnimation;
      if (anim != null && mounted) {
        setState(() => _dragOffset = anim.value);
      }
    });

    _slideController.forward();
  }

  @override
  void didUpdateWidget(covariant _GlobalBattleInviteBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.invitations.length != oldWidget.invitations.length) {
      if (_currentPage >= widget.invitations.length &&
          widget.invitations.isNotEmpty) {
        _currentPage = widget.invitations.length - 1;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _pageController.hasClients) {
            _pageController.jumpToPage(_currentPage);
          }
        });
      }
    }

    final newTopId =
    widget.invitations.isNotEmpty ? widget.invitations.first.id : null;
    if (newTopId != null && newTopId != _lastTopInvitationId) {
      _lastTopInvitationId = newTopId;
      _isDismissing = false;
      _dragOffset = 0.0;
      _slideController.forward(from: 0.0);
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _pulseController.dispose();
    _snapController.dispose();
    _shimmerController.dispose();
    _glowController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onVerticalDragStart(DragStartDetails details) {
    if (_isDismissing) return;
    _snapController.stop();
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    if (_isDismissing) return;
    setState(() {
      final next = _dragOffset + details.delta.dy;
      _dragOffset = next > 0 ? next * 0.16 : next;
    });
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    if (_isDismissing) return;
    final velocity = details.primaryVelocity ?? 0.0;
    if (_dragOffset < -48 || velocity < -300) {
      HapticFeedback.mediumImpact();
      _dismissBanner();
    } else {
      _snapToZero();
    }
  }

  void _snapToZero() {
    _snapAnimation = Tween<double>(begin: _dragOffset, end: 0.0).animate(
      CurvedAnimation(parent: _snapController, curve: Curves.easeOutBack),
    );
    _snapController.forward(from: 0.0);
  }

  Future<void> _dismissBanner() async {
    if (_isDismissing) return;
    _isDismissing = true;
    await _slideController.reverse();
    if (mounted) {
      _dragOffset = 0.0;
      widget.onDismiss();
    }
  }

  Future<void> _handleRespond(
      BattleInvitationModel inv, {
        required bool accept,
      }) async {
    if (_respondingId != null) return;
    HapticFeedback.selectionClick();
    setState(() => _respondingId = inv.id);
    try {
      await widget.onRespond(inv, accept: accept);
    } finally {
      if (mounted) {
        setState(() => _respondingId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.invitations.isEmpty) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    final total = widget.invitations.length;
    final dragOpacity = (1.0 + (_dragOffset / 200.0)).clamp(0.3, 1.0);
    final dragScale = (1.0 + (_dragOffset / 900.0)).clamp(0.94, 1.0);

    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: ScaleTransition(
          scale: _scaleAnimation,
          alignment: Alignment.topCenter,
          child: Transform.translate(
            offset: Offset(0, _dragOffset),
            child: Transform.scale(
              scale: dragScale,
              alignment: Alignment.topCenter,
              child: Opacity(
                opacity: dragOpacity,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: _onVerticalDragStart,
                  onVerticalDragUpdate: _onVerticalDragUpdate,
                  onVerticalDragEnd: _onVerticalDragEnd,
                  child: Material(
                    color: Colors.transparent,
                    child: AnimatedBuilder(
                      animation: _glowController,
                      builder: (context, child) {
                        final glow = 0.16 + (_glowController.value * 0.14);
                        return Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22.r),
                            boxShadow: [
                              BoxShadow(
                                color:
                                AppColors.tertiary.withValues(alpha: glow),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                                spreadRadius: -6,
                              ),
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.5),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                                spreadRadius: -2,
                              ),
                            ],
                          ),
                          child: child,
                        );
                      },
                      child: _buildBannerSurface(context, textTheme, total),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBannerSurface(
      BuildContext context,
      TextTheme textTheme,
      int total,
      ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22.r),
        gradient: LinearGradient(
          colors: [
            AppColors.surfaceCard,
            AppColors.surfaceElevated.withValues(alpha: 0.99),
            AppColors.surfaceCard,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.55, 1.0],
        ),
        border: Border.all(
          color: AppColors.tertiary.withValues(alpha: 0.42),
          width: 1.2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22.r),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildShimmerBar(),
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 12.h, 10.w, 8.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeader(textTheme, total),
                  SizedBox(height: 12.h),
                  if (total == 1)
                    _InviteBannerCard(
                      invitation: widget.invitations.first,
                      isBusy: _respondingId == widget.invitations.first.id,
                      onAccept: () => _handleRespond(
                        widget.invitations.first,
                        accept: true,
                      ),
                      onReject: () => _handleRespond(
                        widget.invitations.first,
                        accept: false,
                      ),
                    )
                  else ...[
                    SizedBox(
                      height: 168.h,
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: total,
                        physics: const BouncingScrollPhysics(),
                        onPageChanged: (idx) {
                          HapticFeedback.selectionClick();
                          setState(() => _currentPage = idx);
                        },
                        itemBuilder: (context, idx) {
                          final inv = widget.invitations[idx];
                          return Padding(
                            padding: EdgeInsets.symmetric(horizontal: 2.w),
                            child: _InviteBannerCard(
                              invitation: inv,
                              isBusy: _respondingId == inv.id,
                              onAccept: () => _handleRespond(inv, accept: true),
                              onReject: () =>
                                  _handleRespond(inv, accept: false),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: 8.h),
                    _buildPageDots(total),
                  ],
                  SizedBox(height: 10.h),
                  _buildDragHandle(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerBar() {
    return SizedBox(
      height: 3.h,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _shimmerController,
        builder: (context, _) {
          final t = _shimmerController.value;
          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.tertiary.withValues(alpha: 0.35),
                  AppColors.primaryLight,
                  AppColors.tertiaryLight,
                  AppColors.tertiary.withValues(alpha: 0.35),
                ],
                stops: [
                  (t - 0.3).clamp(0.0, 1.0),
                  (t - 0.1).clamp(0.0, 1.0),
                  (t + 0.1).clamp(0.0, 1.0),
                  (t + 0.3).clamp(0.0, 1.0),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(TextTheme textTheme, int total) {
    return Row(
      children: [
        ScaleTransition(
          scale: _pulseAnimation,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 32.w,
                height: 32.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      AppColors.tertiary.withValues(alpha: 0.28),
                      AppColors.tertiary.withValues(alpha: 0.12),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: Border.all(
                    color: AppColors.tertiary.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.tertiary.withValues(alpha: 0.35),
                      blurRadius: 10,
                      spreadRadius: -1,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.notifications_active_rounded,
                  size: 16.sp,
                  color: AppColors.tertiaryLight,
                ),
              ),
              Positioned(
                top: -1,
                right: -1,
                child: Container(
                  width: 9.w,
                  height: 9.w,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.surfaceCard,
                      width: 1.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.error.withValues(alpha: 0.6),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                LocaleKeys.battleInvitation.tr().toUpperCase(),
                style: textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.tertiaryLight,
                  fontSize: 9.5.sp,
                  letterSpacing: 1.1,
                  height: 1.2,
                ),
              ),
              SizedBox(height: 1.h),
              Text(
                'Incoming Duel Challenge',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  fontSize: 13.sp,
                  letterSpacing: -0.1,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        if (total > 1)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AppColors.tertiary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(99.r),
              border: Border.all(
                color: AppColors.tertiary.withValues(alpha: 0.42),
              ),
            ),
            child: Text(
              '${_currentPage + 1} / $total',
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w800,
                color: AppColors.tertiaryLight,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          )
        else
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(99.r),
              border: Border.all(
                color: AppColors.error.withValues(alpha: 0.42),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 5.5.w,
                  height: 5.5.w,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.error.withValues(alpha: 0.8),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 4.5.w),
                Text(
                  'LIVE',
                  style: TextStyle(
                    fontSize: 8.5.sp,
                    fontWeight: FontWeight.w900,
                    color: AppColors.error,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        SizedBox(width: 2.w),
        _HeaderIconButton(
          icon: Icons.keyboard_arrow_up_rounded,
          onTap: _dismissBanner,
          tooltip: 'Dismiss',
        ),
      ],
    );
  }

  Widget _buildPageDots(int total) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (i) {
        final isActive = i == _currentPage;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          margin: EdgeInsets.symmetric(horizontal: 3.w),
          width: isActive ? 18.w : 6.w,
          height: 4.5.h,
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.tertiaryLight
                : AppColors.textMuted.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(99.r),
            boxShadow: isActive
                ? [
              BoxShadow(
                color: AppColors.tertiaryLight.withValues(alpha: 0.5),
                blurRadius: 6,
              ),
            ]
                : null,
          ),
        );
      }),
    );
  }

  Widget _buildDragHandle() {
    return Container(
      width: 42.w,
      height: 4.h,
      decoration: BoxDecoration(
        color: AppColors.textMuted.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(99.r),
      ),
    );
  }
}

// =============================================================================
// Header Icon Button
// =============================================================================

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(99.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99.r),
        splashColor: AppColors.tertiary.withValues(alpha: 0.15),
        highlightColor: AppColors.tertiary.withValues(alpha: 0.08),
        child: Padding(
          padding: EdgeInsets.all(6.w),
          child: Icon(
            icon,
            size: 20.sp,
            color: AppColors.textMuted,
          ),
        ),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: button) : button;
  }
}

// =============================================================================
// Invite Banner Card
// =============================================================================

class _InviteBannerCard extends StatelessWidget {
  final BattleInvitationModel invitation;
  final bool isBusy;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _InviteBannerCard({
    required this.invitation,
    required this.isBusy,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final inv = invitation;

    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.55),
          width: 1,
        ),
        gradient: LinearGradient(
          colors: [
            AppColors.surface.withValues(alpha: 0.7),
            AppColors.surface.withValues(alpha: 0.4),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _InviteBannerAvatar(
                name: inv.inviterName,
                photoUrl: inv.inviterPhotoUrl,
                level: inv.inviterLevel,
              ),
              SizedBox(width: 11.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inv.inviterName,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        fontSize: 14.sp,
                        letterSpacing: -0.2,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      LocaleKeys.invitedYou.tr(
                        namedArgs: {'name': inv.inviterName},
                      ),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 5.h,
            children: [
              _InviteMetaPill(
                icon: Icons.category_rounded,
                label: inv.category,
                color: AppColors.primaryLight,
              ),
              _InviteMetaPill(
                icon: Icons.speed_rounded,
                label: inv.difficulty.localizedLabel.toUpperCase(),
                color: AppColors.tertiaryLight,
              ),
              _InviteMetaPill(
                icon: Icons.help_outline_rounded,
                label: LocaleKeys.questionsShort.tr(
                  namedArgs: {'count': '${inv.questionCount}'},
                ),
                color: AppColors.secondaryLight,
              ),
            ],
          ),
          SizedBox(height: 11.h),
          Row(
            children: [
              Expanded(
                child: _InviteActionPill(
                  label: LocaleKeys.rejectInvitation.tr(),
                  icon: Icons.close_rounded,
                  color: AppColors.error,
                  filled: false,
                  onTap: isBusy ? null : onReject,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                flex: 2,
                child: _InviteActionPill(
                  label: LocaleKeys.acceptInvitation.tr(),
                  icon: Icons.flash_on_rounded,
                  color: AppColors.success,
                  filled: true,
                  isLoading: isBusy,
                  onTap: isBusy ? null : onAccept,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Avatar
// =============================================================================

class _InviteBannerAvatar extends StatelessWidget {
  final String name;
  final String photoUrl;
  final int level;

  const _InviteBannerAvatar({
    required this.name,
    required this.photoUrl,
    required this.level,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    final hasPhoto = photoUrl.trim().isNotEmpty;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 42.w,
          height: 42.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppColors.tertiary, AppColors.primaryLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: AppColors.surfaceCard, width: 2),
            boxShadow: [
              BoxShadow(
                color: AppColors.tertiary.withValues(alpha: 0.3),
                blurRadius: 8,
                spreadRadius: -2,
              ),
            ],
          ),
          child: ClipOval(
            child: hasPhoto
                ? Image.network(
              photoUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(initial),
            )
                : _fallback(initial),
          ),
        ),
        if (level > 0)
          Positioned(
            bottom: -3.h,
            right: -3.w,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.2.h),
              decoration: BoxDecoration(
                color: AppColors.tertiary,
                borderRadius: BorderRadius.circular(99.r),
                border: Border.all(color: AppColors.surfaceCard, width: 1.6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                'Lvl $level',
                style: TextStyle(
                  fontSize: 7.5.sp,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _fallback(String initial) {
    return ColoredBox(
      color: AppColors.tertiary.withValues(alpha: 0.85),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 15.sp,
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Meta Pill
// =============================================================================

class _InviteMetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InviteMetaPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.5.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(99.r),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.sp, color: color),
          SizedBox(width: 4.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5.sp,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Action Pill
// =============================================================================

class _InviteActionPill extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
  final bool isLoading;
  final VoidCallback? onTap;

  const _InviteActionPill({
    required this.label,
    required this.icon,
    required this.color,
    required this.filled,
    this.isLoading = false,
    this.onTap,
  });

  @override
  State<_InviteActionPill> createState() => _InviteActionPillState();
}

class _InviteActionPillState extends State<_InviteActionPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null && !widget.isLoading;
    final content = widget.isLoading
        ? SizedBox(
      width: 15.w,
      height: 15.w,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: widget.filled ? Colors.white : widget.color,
      ),
    )
        : Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          widget.icon,
          size: 14.sp,
          color: widget.filled ? Colors.white : widget.color,
        ),
        SizedBox(width: 5.w),
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5.sp,
              fontWeight:
              widget.filled ? FontWeight.w800 : FontWeight.w700,
              color: widget.filled ? Colors.white : widget.color,
              letterSpacing: 0.1,
            ),
          ),
        ),
      ],
    );

    final radius = BorderRadius.circular(11.r);

    Widget child;
    if (widget.filled) {
      child = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            colors: [
              widget.color,
              widget.color.withValues(alpha: 0.82),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: enabled
              ? [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
              spreadRadius: -2,
            ),
          ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: enabled ? widget.onTap : null,
            onHighlightChanged: (v) {
              if (enabled && mounted) setState(() => _pressed = v);
            },
            splashColor: Colors.white.withValues(alpha: 0.18),
            highlightColor: Colors.white.withValues(alpha: 0.08),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 9.h),
              child: Center(child: content),
            ),
          ),
        ),
      );
    } else {
      child = Material(
        color: widget.color.withValues(alpha: _pressed ? 0.2 : 0.1),
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? widget.onTap : null,
          onHighlightChanged: (v) {
            if (enabled && mounted) setState(() => _pressed = v);
          },
          splashColor: widget.color.withValues(alpha: 0.15),
          highlightColor: widget.color.withValues(alpha: 0.08),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 9.h),
            child: Center(child: content),
          ),
        ),
      );
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: enabled || widget.isLoading ? 1.0 : 0.5,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 120),
        scale: _pressed ? 0.97 : 1.0,
        child: child,
      ),
    );
  }
}