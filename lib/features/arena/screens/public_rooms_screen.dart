import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/localization/locale_keys.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../models/battle_models.dart';
import '../repository/arena_repository.dart';
import '../widgets/public_room_card.dart';
import 'battle_room_screen.dart';

class PublicRoomsScreen extends StatefulWidget {
  final List<ArenaPlayerModel> friends;

  const PublicRoomsScreen({super.key, this.friends = const []});

  @override
  State<PublicRoomsScreen> createState() => _PublicRoomsScreenState();
}

class _PublicRoomsScreenState extends State<PublicRoomsScreen> {
  String? _joiningRoomId;

  @override
  void initState() {
    super.initState();
    getIt<ArenaRepository>().cleanupExpiredRooms();
  }

  Future<void> _joinRoom(BattleRoomModel room) async {
    if (_joiningRoomId != null) return;
    setState(() => _joiningRoomId = room.id);
    try {
      await getIt<ArenaRepository>().joinBattleRoom(room.id);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => BattleRoomScreen(
            battleId: room.id,
            friends: widget.friends,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content:
                  Text(e.toString().replaceFirst('Exception: ', '')),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _joiningRoomId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: LocaleKeys.publicRooms.tr(),
              showBackButton: true,
            ),
            Expanded(
              child: StreamBuilder<List<BattleRoomModel>>(
        stream: getIt<ArenaRepository>().watchPublicRooms(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryLight),
            );
          }

          final rooms = snapshot.data ?? const <BattleRoomModel>[];
          if (rooms.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(24.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.meeting_room_outlined,
                      size: 48.sp,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      LocaleKeys.noPublicRooms.tr(),
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: EdgeInsets.all(AppConstants.horizontalPadding.w),
            itemCount: rooms.length,
            separatorBuilder: (_, _) => SizedBox(height: 10.h),
            itemBuilder: (context, index) =>
                PublicRoomCard(
              room: rooms[index],
              isJoining: _joiningRoomId == rooms[index].id,
              isBusy: _joiningRoomId != null,
              onJoin: () => _joinRoom(rooms[index]),
            ),
          );
              },
            ),
          ),
        ],
      ),
    ),
  );
  }
}
