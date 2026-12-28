import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../flashcard/domain/repositories/flashcard_repository.dart';

/// Home dashboard entry point into the Flashcards feature.
/// Shows the number of cards due for revision today.
class FlashcardsEntryCard extends StatefulWidget {
  const FlashcardsEntryCard({super.key});

  @override
  State<FlashcardsEntryCard> createState() => _FlashcardsEntryCardState();
}

class _FlashcardsEntryCardState extends State<FlashcardsEntryCard> {
  int _dueCount = 0;
  bool _hasDecks = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = getIt<FlashcardRepository>();
      final due = await repo.getDueCount();
      final decks = await repo.getDecks();
      if (!mounted) return;
      setState(() {
        _dueCount = due;
        _hasDecks = decks.isNotEmpty;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      borderRadius: BorderRadius.circular(18.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(18.r),
        onTap: () => AppRouter.goToFlashcards(context).then((_) => _load()),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                AppColors.primary.withValues(alpha: 0.22),
                AppColors.secondary.withValues(alpha: 0.14),
              ],
            ),
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: AppColors.primaryLight.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46.w,
                height: 46.w,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                  ),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(
                  Icons.style_rounded,
                  color: Colors.white,
                  size: 24.sp,
                ),
              ),
              SizedBox(width: 14.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'flashcards.title'.tr(),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      _hasDecks
                          ? (_dueCount > 0
                                ? 'flashcards.home_due_hint'.tr(
                                    namedArgs: {'count': '$_dueCount'},
                                  )
                                : 'flashcards.home_all_caught'.tr())
                          : 'flashcards.home_empty_hint'.tr(),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11.5.sp,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16.sp,
                color: AppColors.primaryLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
