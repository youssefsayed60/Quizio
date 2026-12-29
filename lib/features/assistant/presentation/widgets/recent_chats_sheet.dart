import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_dialogs.dart';
import '../../data/models/assistant_models.dart';
import '../../data/services/assistant_chat_history_service.dart';

/// Modal bottom sheet listing the user's recent AI assistant conversations.
/// Returns the selected chat id via [Navigator.pop].
class RecentChatsSheet extends StatefulWidget {
  const RecentChatsSheet({super.key});

  @override
  State<RecentChatsSheet> createState() => _RecentChatsSheetState();
}

class _RecentChatsSheetState extends State<RecentChatsSheet> {
  final AssistantChatHistoryService _history =
      getIt<AssistantChatHistoryService>();

  List<AssistantChatSummary>? _chats;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final chats = await _history.listChats();
      if (!mounted) return;
      setState(() {
        _chats = chats;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  Future<void> _delete(AssistantChatSummary chat) async {
    final confirmed = await AppDialogs.showConfirm(
      context,
      title: LocaleKeys.assistantDeleteChatTitle.tr(),
      message: LocaleKeys.assistantDeleteChatMessage.tr(
        namedArgs: {'title': chat.title},
      ),
      confirmLabel: LocaleKeys.delete.tr(),
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (confirmed != true) return;
    await _history.deleteChat(chat.id);
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: 0.6.sh),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 10.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 10.h),
              child: Row(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 20.sp,
                    color: AppColors.primaryLight,
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    LocaleKeys.assistantRecentChats.tr(),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(child: _buildList()),
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_chats == null && !_failed) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 40.h),
        child: Center(
          child: SizedBox(
            width: 26.w,
            height: 26.w,
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primaryLight,
            ),
          ),
        ),
      );
    }
    if (_failed) {
      return _SheetMessage(
        icon: Icons.cloud_off_rounded,
        text: LocaleKeys.loadError.tr(),
        actionLabel: LocaleKeys.retry.tr(),
        onAction: _load,
      );
    }
    final chats = _chats ?? const [];
    if (chats.isEmpty) {
      return _SheetMessage(
        icon: Icons.chat_bubble_outline_rounded,
        text: LocaleKeys.assistantNoChats.tr(),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 16.h),
      itemCount: chats.length,
      separatorBuilder: (_, _) => SizedBox(height: 6.h),
      itemBuilder: (context, index) {
        final chat = chats[index];
        return Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14.r),
          child: InkWell(
            borderRadius: BorderRadius.circular(14.r),
            onTap: () => Navigator.of(context).pop(chat.id),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: AppColors.border.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38.w,
                    height: 38.w,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chat_bubble_rounded,
                      size: 17.sp,
                      color: AppColors.primaryLight,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chat.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          chat.lastMessagePreview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    DateFormat('MMM d, h:mm a')
                        .format(chat.updatedAt.toLocal()),
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18.sp,
                      color: AppColors.textMuted,
                    ),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _delete(chat),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SheetMessage extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _SheetMessage({
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 32.h, horizontal: 24.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36.sp, color: AppColors.textMuted),
          SizedBox(height: 10.h),
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: 12.h),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
