import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../bloc/arena_bloc.dart';
import '../bloc/arena_event.dart';
import '../models/battle_models.dart';

/// A heads-up in-app notification banner that slides down from the very top
/// of the device whenever there are pending battle invitations.
/// Users can swipe it up (or tap the collapse chevron) to dismiss it smoothly.
class PendingInvitationsSection extends StatefulWidget {
  final List<BattleInvitationModel> invitations;
  final VoidCallback? onDismiss;

  const PendingInvitationsSection({
    super.key,
    required this.invitations,
    this.onDismiss,
  });

  @override
  State<PendingInvitationsSection> createState() =>
      _PendingInvitationsSectionState();
}

class _PendingInvitationsSectionState extends State<PendingInvitationsSection>
    with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final AnimationController _pulseController;
  late final AnimationController _snapController;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _pulseAnimation;

  late PageController _pageController;
  int _currentPage = 0;

  double _dragOffset = 0.0;
  Animation<double>? _snapAnimation;
  bool _isDismissing = false;
  String? _lastTopInvitationId;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _lastTopInvitationId =
        widget.invitations.isNotEmpty ? widget.invitations.first.id : null;

    // Notification drop-down animation from the very top edge of the device.
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      reverseDuration: const Duration(milliseconds: 260),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.35),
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
        curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
        reverseCurve: Curves.easeIn,
      ),
    );

    // Live notification glow / bell pulse.
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );

    // Spring-back / swipe-away helper controller.
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )..addListener(() {
        final anim = _snapAnimation;
        if (anim != null && mounted) {
          setState(() => _dragOffset = anim.value);
        }
      });

    _slideController.forward();
  }

  @override
  void didUpdateWidget(covariant PendingInvitationsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.invitations.length != oldWidget.invitations.length) {
      if (_currentPage >= widget.invitations.length &&
          widget.invitations.isNotEmpty) {
        _currentPage = widget.invitations.length - 1;
      }
    }

    final newTopId =
        widget.invitations.isNotEmpty ? widget.invitations.first.id : null;
    if (newTopId != null && newTopId != _lastTopInvitationId) {
      _lastTopInvitationId = newTopId;
      _isDismissing = false;
      _dragOffset = 0.0;
      _slideController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _pulseController.dispose();
    _snapController.dispose();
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
      // Allow free upward swipe; apply gentle rubber-band resistance downward.
      _dragOffset = next > 0 ? next * 0.18 : next;
    });
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    if (_isDismissing) return;
    final velocity = details.primaryVelocity ?? 0.0;
    final shouldDismiss = _dragOffset < -52 || velocity < -320;

    if (shouldDismiss) {
      _dismissBanner();
    } else {
      _snapToZero();
    }
  }

  void _snapToZero() {
    _snapAnimation = Tween<double>(
      begin: _dragOffset,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: _snapController,
        curve: Curves.easeOutBack,
      ),
    );
    _snapController.forward(from: 0.0);
  }

  Future<void> _dismissBanner() async {
    if (_isDismissing) return;
    _isDismissing = true;
    await _slideController.reverse();
    if (mounted) {
      _dragOffset = 0.0;
      widget.onDismiss?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.invitations.isEmpty) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    final total = widget.invitations.length;
    final dragOpacity = (1.0 + (_dragOffset / 180.0)).clamp(0.35, 1.0);

    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Transform.translate(
          offset: Offset(0, _dragOffset),
          child: Opacity(
            opacity: dragOpacity,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragStart: _onVerticalDragStart,
              onVerticalDragUpdate: _onVerticalDragUpdate,
              onVerticalDragEnd: _onVerticalDragEnd,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: AppColors.tertiary.withValues(alpha: 0.5),
                      width: 1.2,
                    ),
                    gradient: LinearGradient(
                      colors: [
                        AppColors.surfaceCard,
                        AppColors.surfaceElevated.withValues(alpha: 0.98),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.tertiary.withValues(alpha: 0.22),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                        spreadRadius: -4,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.42),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20.r),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Top Glowing Notification Accent Bar
                        Container(
                          height: 2.5.h,
                          width: double.infinity,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.tertiary,
                                AppColors.primaryLight,
                                AppColors.tertiaryLight,
                              ],
                            ),
                          ),
                        ),

                        Padding(
                          padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 6.h),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Header Row (Bell + Title + Badge + Dismiss)
                              Row(
                                children: [
                                  ScaleTransition(
                                    scale: _pulseAnimation,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Container(
                                          width: 30.w,
                                          height: 30.w,
                                          decoration: BoxDecoration(
                                            color: AppColors.tertiary
                                                .withValues(alpha: 0.18),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.tertiary
                                                  .withValues(alpha: 0.45),
                                            ),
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
                                            width: 8.5.w,
                                            height: 8.5.w,
                                            decoration: BoxDecoration(
                                              color: AppColors.error,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.surfaceCard,
                                                width: 1.5,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 9.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          LocaleKeys.battleInvitation
                                              .tr()
                                              .toUpperCase(),
                                          style: textTheme.labelSmall?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.tertiaryLight,
                                            fontSize: 10.sp,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                        Text(
                                          'Incoming Duel Challenge',
                                          style: textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                            fontSize: 12.5.sp,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Count / LIVE Pill
                                  if (total > 1)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8.w,
                                        vertical: 3.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.tertiary
                                            .withValues(alpha: 0.15),
                                        borderRadius:
                                            BorderRadius.circular(99.r),
                                        border: Border.all(
                                          color: AppColors.tertiary
                                              .withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Text(
                                        '${_currentPage + 1} / $total',
                                        style: TextStyle(
                                          fontSize: 10.5.sp,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.tertiaryLight,
                                        ),
                                      ),
                                    )
                                  else
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 7.w,
                                        vertical: 3.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.error
                                            .withValues(alpha: 0.14),
                                        borderRadius:
                                            BorderRadius.circular(99.r),
                                        border: Border.all(
                                          color: AppColors.error
                                              .withValues(alpha: 0.4),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 5.5.w,
                                            height: 5.5.w,
                                            decoration: const BoxDecoration(
                                              color: AppColors.error,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          SizedBox(width: 4.w),
                                          Text(
                                            'LIVE',
                                            style: TextStyle(
                                              fontSize: 9.sp,
                                              fontWeight: FontWeight.w900,
                                              color: AppColors.error,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                  SizedBox(width: 4.w),
                                  InkWell(
                                    onTap: _dismissBanner,
                                    borderRadius: BorderRadius.circular(99.r),
                                    child: Padding(
                                      padding: EdgeInsets.all(4.w),
                                      child: Icon(
                                        Icons.keyboard_arrow_up_rounded,
                                        size: 20.sp,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              SizedBox(height: 10.h),

                              // Body: Single invitation or PageView for multiple
                              if (total == 1)
                                _InvitationCardItem(
                                  invitation: widget.invitations.first,
                                )
                              else ...[
                                SizedBox(
                                  height: 162.h,
                                  child: PageView.builder(
                                    controller: _pageController,
                                    itemCount: total,
                                    onPageChanged: (idx) {
                                      setState(() => _currentPage = idx);
                                    },
                                    itemBuilder: (context, idx) {
                                      return _InvitationCardItem(
                                        invitation: widget.invitations[idx],
                                      );
                                    },
                                  ),
                                ),
                                SizedBox(height: 6.h),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(total, (i) {
                                    final isActive = i == _currentPage;
                                    return AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 250),
                                      margin:
                                          EdgeInsets.symmetric(horizontal: 3.w),
                                      width: isActive ? 16.w : 6.w,
                                      height: 5.h,
                                      decoration: BoxDecoration(
                                        color: isActive
                                            ? AppColors.tertiaryLight
                                            : AppColors.textMuted
                                                .withValues(alpha: 0.3),
                                        borderRadius:
                                            BorderRadius.circular(99.r),
                                      ),
                                    );
                                  }),
                                ),
                              ],

                              SizedBox(height: 8.h),

                              // Notification Swipe-Up Handle Bar
                              Container(
                                width: 38.w,
                                height: 4.h,
                                decoration: BoxDecoration(
                                  color: AppColors.textMuted
                                      .withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(99.r),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
}

class _InvitationCardItem extends StatelessWidget {
  final BattleInvitationModel invitation;

  const _InvitationCardItem({required this.invitation});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final inv = invitation;

    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Inviter Profile Row
          Row(
            children: [
              _InviterAvatar(
                name: inv.inviterName,
                photoUrl: inv.inviterPhotoUrl,
                level: inv.inviterLevel,
              ),
              SizedBox(width: 12.w),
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
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w500,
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

          // Metadata Pills
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: [
              _MetaPill(
                icon: Icons.category_rounded,
                label: inv.category,
                color: AppColors.primaryLight,
              ),
              _MetaPill(
                icon: Icons.speed_rounded,
                label: inv.difficulty.localizedLabel.toUpperCase(),
                color: AppColors.tertiaryLight,
              ),
              _MetaPill(
                icon: Icons.help_outline_rounded,
                label: LocaleKeys.questionsShort.tr(
                  namedArgs: {'count': '${inv.questionCount}'},
                ),
                color: AppColors.secondaryLight,
              ),
            ],
          ),

          SizedBox(height: 12.h),

          // Action Buttons (Reject / Accept)
          Row(
            children: [
              Expanded(
                child: _ActionPill(
                  label: LocaleKeys.rejectInvitation.tr(),
                  icon: Icons.close_rounded,
                  color: AppColors.error,
                  filled: false,
                  onTap: () => context.read<ArenaBloc>().add(
                    ArenaRespondToInvitation(
                      invitation: inv,
                      accept: false,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                flex: 2,
                child: _ActionPill(
                  label: LocaleKeys.acceptInvitation.tr(),
                  icon: Icons.flash_on_rounded,
                  color: AppColors.success,
                  filled: true,
                  onTap: () => context.read<ArenaBloc>().add(
                    ArenaRespondToInvitation(
                      invitation: inv,
                      accept: true,
                    ),
                  ),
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
// Helper Components
// =============================================================================

class _InviterAvatar extends StatelessWidget {
  final String name;
  final String photoUrl;
  final int level;

  const _InviterAvatar({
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
            gradient: LinearGradient(
              colors: [
                AppColors.tertiary,
                AppColors.primaryLight,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.tertiary.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
            border: Border.all(color: AppColors.surfaceCard, width: 2),
          ),
          child: ClipOval(
            child: hasPhoto
                ? Image.network(
                    photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _buildFallback(initial),
                  )
                : _buildFallback(initial),
          ),
        ),
        if (level > 0)
          Positioned(
            bottom: -3.h,
            right: -3.w,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
              decoration: BoxDecoration(
                color: AppColors.tertiary,
                borderRadius: BorderRadius.circular(99.r),
                border: Border.all(color: AppColors.surfaceCard, width: 1.5),
              ),
              child: Text(
                'Lvl $level',
                style: TextStyle(
                  fontSize: 8.sp,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFallback(String initial) {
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

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99.r),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.sp, color: color),
          SizedBox(width: 4.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

  const _ActionPill({
    required this.label,
    required this.icon,
    required this.color,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (filled) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10.r),
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.85)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
          child: InkWell(
            borderRadius: BorderRadius.circular(10.r),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 9.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 15.sp, color: Colors.white),
                  SizedBox(width: 5.w),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(10.r),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 9.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15.sp, color: color),
              SizedBox(width: 5.w),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
