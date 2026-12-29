import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/localization/locale_keys.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../data/models/assistant_models.dart';
import '../../data/services/assistant_chat_history_service.dart';
import '../../data/services/assistant_chat_service.dart';
import '../bloc/assistant_chat_cubit.dart';
import '../widgets/recent_chats_sheet.dart';

/// Route arguments for the assistant screen.
class AssistantRouteArgs {
  /// Optional question auto-sent when the chat opens (e.g. from a
  /// learning-path "explain this" step).
  final String? initialPrompt;

  /// Optional existing chat to resume from Firestore history.
  final String? chatId;

  const AssistantRouteArgs({this.initialPrompt, this.chatId});
}

/// Full-screen AI study assistant: bilingual chat grounded in the student's
/// uploaded materials and performance context.
class AssistantScreen extends StatelessWidget {
  final String? initialPrompt;
  final String? chatId;

  const AssistantScreen({super.key, this.initialPrompt, this.chatId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AssistantChatCubit(
        chatService: getIt<AssistantChatService>(),
        historyService: getIt<AssistantChatHistoryService>(),
        welcomeText: LocaleKeys.assistantWelcome.tr(),
        initialPrompt: initialPrompt,
        resumeChatId: chatId,
      )..start(),
      child: const _AssistantView(),
    );
  }
}

class _AssistantView extends StatefulWidget {
  const _AssistantView();

  @override
  State<_AssistantView> createState() => _AssistantViewState();
}

class _AssistantViewState extends State<_AssistantView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openRecentChats(BuildContext context) async {
    final chatId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const RecentChatsSheet(),
    );
    if (chatId != null && chatId.isNotEmpty && context.mounted) {
      await AppRouter.goToAssistant(context, chatId: chatId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              showBackButton: true,
              title: LocaleKeys.assistantTitle.tr(),
              subtitle: LocaleKeys.assistantSubtitle.tr(),
              actions: [
                _TopBarAction(
                  icon: Icons.history_rounded,
                  tooltip: LocaleKeys.assistantRecentChats.tr(),
                  onTap: () => _openRecentChats(context),
                ),
                _TopBarAction(
                  icon: Icons.add_comment_outlined,
                  tooltip: LocaleKeys.assistantNewChat.tr(),
                  onTap: () => AppRouter.goToAssistant(context),
                ),
              ],
            ),
            Expanded(
              child: BlocConsumer<AssistantChatCubit, AssistantChatState>(
                listenWhen: (prev, next) =>
                    prev.messages.length != next.messages.length ||
                    prev.isSending != next.isSending ||
                    (prev.errorMessage != next.errorMessage &&
                        next.errorMessage != null),
                listener: (context, state) {
                  // Keep the newest message in view (reverse:true =>
                  // offset 0 is the bottom of the conversation).
                  if (_scrollController.hasClients &&
                      _scrollController.offset < 120) {
                    _scrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                    );
                  }
                  if (state.errorMessage != null) {
                    final key = state.errorMessage == 'connection'
                        ? LocaleKeys.assistantErrorConnection
                        : LocaleKeys.assistantErrorGeneric;
                    AppSnackBar.showError(context, key.tr());
                    context.read<AssistantChatCubit>().clearError();
                  }
                },
                builder: (context, state) {
                  switch (state.status) {
                    case AssistantChatStatus.loading:
                      return const _LoadingView();
                    case AssistantChatStatus.error:
                      return _ErrorView(
                        onRetry: () =>
                            context.read<AssistantChatCubit>().start(),
                      );
                    case AssistantChatStatus.ready:
                      return _ChatList(
                        scrollController: _scrollController,
                        onSuggestionTap: (prompt) => context
                            .read<AssistantChatCubit>()
                            .sendMessage(prompt.tr()),
                      );
                  }
                },
              ),
            ),
            const _Composer(),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.4),
                  blurRadius: 24,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: SizedBox(
              width: 32.w,
              height: 32.w,
              child: const CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primaryLight,
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            LocaleKeys.assistantPreparing.tr(),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 44.sp,
              color: AppColors.textMuted,
            ),
            SizedBox(height: 14.h),
            Text(
              LocaleKeys.assistantErrorGeneric.tr(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            SizedBox(height: 18.h),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(LocaleKeys.retry.tr()),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatList extends StatelessWidget {
  final ScrollController scrollController;
  final ValueChanged<String> onSuggestionTap;

  const _ChatList({
    required this.scrollController,
    required this.onSuggestionTap,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AssistantChatCubit, AssistantChatState>(
      buildWhen: (prev, next) =>
          prev.messages != next.messages ||
          prev.isSending != next.isSending ||
          prev.hasStudyMaterials != next.hasStudyMaterials ||
          prev.materialCount != next.materialCount,
      builder: (context, state) {
        final messages = state.messages;
        final showSuggestions = messages.length <= 1 && !state.isSending;

        return Column(
          children: [
            if (state.hasStudyMaterials)
              _ContextBanner(count: state.materialCount),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                reverse: true,
                addRepaintBoundaries: true,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                itemCount: messages.length + (state.isSending ? 1 : 0),
                itemBuilder: (context, index) {
                  // reverse:true -> index 0 is the newest item.
                  if (state.isSending && index == 0) {
                    return const _TypingBubble();
                  }
                  final msgIndex = state.isSending ? index - 1 : index;
                  final message = messages[messages.length - 1 - msgIndex];
                  if (message.isError) {
                    return _ErrorBubble(
                      key: ValueKey(message.id),
                      kind: message.text,
                      onRetry: () =>
                          context.read<AssistantChatCubit>().retryLast(),
                    );
                  }
                  return _AnimatedBubble(
                    key: ValueKey(message.id),
                    child: message.isUser
                        ? _MessageBubble(message: message)
                        : _AssistantArticle(message: message),
                  );
                },
              ),
            ),
            if (showSuggestions) _SuggestionChips(onTap: onSuggestionTap),
          ],
        );
      },
    );
  }
}

class _ContextBanner extends StatelessWidget {
  final int count;

  const _ContextBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 0),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.primaryLight.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.menu_book_rounded,
            size: 16.sp,
            color: AppColors.primaryLight,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              LocaleKeys.assistantMaterialsContext.tr(
                namedArgs: {'count': '$count'},
              ),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary, fontSize: 11.5.sp),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionChips extends StatelessWidget {
  final ValueChanged<String> onTap;

  const _SuggestionChips({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final suggestions = [
      LocaleKeys.assistantSuggestion1,
      LocaleKeys.assistantSuggestion2,
      LocaleKeys.assistantSuggestion3,
    ];
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.9 + (0.1 * value),
          child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
        );
      },
      child: SizedBox(
        height: 52.h,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          itemCount: suggestions.length,
          separatorBuilder: (_, _) => SizedBox(width: 8.w),
          itemBuilder: (context, index) {
            final label = suggestions[index].tr();
            return ActionChip(
              label: Text(
                label,
                style: TextStyle(fontSize: 12.sp),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              backgroundColor: AppColors.surface,
              side: BorderSide(color: AppColors.border.withValues(alpha: 0.6)),
              labelStyle: TextStyle(color: AppColors.textPrimary),
              onPressed: () => onTap(label),
            );
          },
        ),
      ),
    );
  }
}

/// User messages stay as compact chat bubbles aligned to the end.
class _MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        constraints: BoxConstraints(maxWidth: 0.82.sw),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.secondary],
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16.r),
            topRight: Radius.circular(16.r),
            bottomLeft: Radius.circular(16.r),
            bottomRight: Radius.circular(4.r),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.2),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SelectableText(
          message.text,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Colors.white, height: 1.45, fontSize: 13.5.sp),
        ),
      ),
    );
  }
}

/// AI replies render as full-width "article" cards — like a GPT answer
/// embedded in the page — with a large bold title and lightweight
/// markdown styling (**bold**, *italic*, `code`, "- " bullets).
class _AssistantArticle extends StatelessWidget {
  final ChatMessage message;

  const _AssistantArticle({required this.message});

  static final RegExp _titlePattern = RegExp(
    r'^\s*(?:\*\*(.+?)\*\*|#{1,3}\s+(.+?)\s*#*)\s*:?\s*$',
  );
  static final RegExp _bulletPattern = RegExp(r'^\s*[-•*]\s+');
  static final RegExp _numberedPattern = RegExp(r'^\s*\d+[.)]\s+');

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final lines = message.text.trim().split('\n');

    // Pull a leading "**Title**" / "# Title" line out of the body.
    String? title;
    final firstContent = lines.indexWhere((l) => l.trim().isNotEmpty);
    if (firstContent >= 0) {
      final match = _titlePattern.firstMatch(lines[firstContent].trim());
      if (match != null) {
        title = (match.group(1) ?? match.group(2))
            ?.trim()
            .replaceAll(RegExp(r':\s*$'), '');
        lines.removeAt(firstContent);
      }
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.55)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: AppColors.isDark ? 0.22 : 0.05,
              ),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 22.w,
                  height: 22.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.secondary],
                    ),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 12.sp,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 7.w),
                Text(
                  LocaleKeys.assistantName.tr(),
                  style: textTheme.labelMedium?.copyWith(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryLight,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
            if (title != null && title.isNotEmpty) ...[
              SizedBox(height: 10.h),
              SelectableText(
                title,
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 19.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
            ],
            SizedBox(height: title != null ? 10.h : 8.h),
            ..._buildBody(context, lines.join('\n').trim()),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBody(BuildContext context, String body) {
    if (body.isEmpty) return const [];
    final textTheme = Theme.of(context).textTheme;
    final baseStyle = textTheme.bodyMedium?.copyWith(
      color: AppColors.textPrimary,
      fontSize: 13.5.sp,
      height: 1.55,
    );

    final blocks = <Widget>[];
    final rawLines = body.split('\n');
    var i = 0;
    while (i < rawLines.length) {
      final line = rawLines[i];
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        blocks.add(SizedBox(height: 8.h));
        i++;
        continue;
      }

      // A line that is entirely bold/heading acts as a sub-heading.
      final headingMatch = _titlePattern.firstMatch(trimmed);
      final isBullet = _bulletPattern.hasMatch(line);
      final isNumbered = _numberedPattern.hasMatch(line);

      if (headingMatch != null && !isBullet && !isNumbered) {
        blocks.add(
          Padding(
            padding: EdgeInsets.only(top: 4.h, bottom: 2.h),
            child: SelectableText(
              (headingMatch.group(1) ?? headingMatch.group(2) ?? trimmed)
                  .trim(),
              style: textTheme.titleSmall?.copyWith(
                fontSize: 15.sp,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.3,
              ),
            ),
          ),
        );
        i++;
        continue;
      }

      if (isBullet) {
        final content = line.replaceFirst(_bulletPattern, '');
        blocks.add(
          Padding(
            padding: EdgeInsets.only(bottom: 6.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 7.h),
                  child: Container(
                    width: 5.w,
                    height: 5.w,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryLight,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: SelectableText.rich(
                    TextSpan(children: _inlineSpans(content, baseStyle)),
                  ),
                ),
              ],
            ),
          ),
        );
        i++;
        continue;
      }

      // Merge consecutive plain/numbered lines into one paragraph block.
      final buffer = StringBuffer(trimmed);
      i++;
      while (i < rawLines.length) {
        final next = rawLines[i];
        final nextTrimmed = next.trim();
        if (nextTrimmed.isEmpty ||
            _bulletPattern.hasMatch(next) ||
            _titlePattern.hasMatch(nextTrimmed)) {
          break;
        }
        buffer.write('\n$nextTrimmed');
        i++;
      }
      blocks.add(
        Padding(
          padding: EdgeInsets.only(bottom: 6.h),
          child: SelectableText.rich(
            TextSpan(children: _inlineSpans(buffer.toString(), baseStyle)),
          ),
        ),
      );
    }
    return blocks;
  }

  List<TextSpan> _inlineSpans(String text, TextStyle? base) {
    final spans = <TextSpan>[];
    // Combined token pattern: **bold**, *italic*, `code`.
    final tokenPattern = RegExp(r'\*\*[^*]+\*\*|\*[^*\n]+\*|`[^`]+`');
    var last = 0;
    for (final match in tokenPattern.allMatches(text)) {
      if (match.start > last) {
        spans.add(
          TextSpan(text: text.substring(last, match.start), style: base),
        );
      }
      final token = match.group(0)!;
      if (token.startsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: base?.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('`')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: base?.copyWith(
              color: AppColors.primaryLight,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: base?.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      }
      last = match.end;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last), style: base));
    }
    return spans;
  }
}

/// Wraps a chat bubble with an exhilarating spring scale + slide entrance animation.
class _AnimatedBubble extends StatelessWidget {
  final Widget child;

  const _AnimatedBubble({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.scale(
          scale: 0.85 + (0.15 * value),
          alignment: Alignment.bottomLeft,
          child: Opacity(
            opacity: value.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, 20 * (1 - value)),
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Inline error bubble shown when the AI request fails; offers a retry.
class _ErrorBubble extends StatelessWidget {
  final String kind;
  final VoidCallback onRetry;

  const _ErrorBubble({super.key, required this.kind, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final messageKey = kind == 'connection'
        ? LocaleKeys.assistantErrorConnection
        : LocaleKeys.assistantErrorGeneric;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        constraints: BoxConstraints(maxWidth: 0.82.sw),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 18.sp,
              color: AppColors.error,
            ),
            SizedBox(width: 8.w),
            Flexible(
              child: Text(
                messageKey.tr(),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textPrimary, fontSize: 12.sp),
              ),
            ),
            SizedBox(width: 8.w),
            InkWell(
              onTap: onRetry,
              borderRadius: BorderRadius.circular(14.r),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.refresh_rounded,
                      size: 15.sp,
                      color: AppColors.primaryLight,
                    ),
                    SizedBox(width: 4.w),
                    Text(
                      LocaleKeys.retry.tr(),
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.5)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.1),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                // Staggered wave: each dot peaks at a different phase.
                final phase = (_controller.value + i * 0.33) % 1.0;
                final wave = (phase < 0.5 ? phase * 2 : (1 - phase) * 2).clamp(
                  0.0,
                  1.0,
                );
                return Transform.translate(
                  offset: Offset(0, -6 * wave),
                  child: Container(
                    width: 7.w,
                    height: 7.w,
                    margin: EdgeInsets.symmetric(horizontal: 3.w),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryLight.withValues(
                        alpha: 0.4 + wave * 0.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryLight.withValues(
                            alpha: wave * 0.8,
                          ),
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}

class _Composer extends StatefulWidget {
  const _Composer();

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    _controller.clear();
    context.read<AssistantChatCubit>().sendMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 10.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.4)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textPrimary, fontSize: 13.5.sp),
                decoration: InputDecoration(
                  hintText: LocaleKeys.assistantInputHint.tr(),
                  hintStyle: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13.sp,
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24.r),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            SizedBox(width: 10.w),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) {
                return BlocBuilder<AssistantChatCubit, AssistantChatState>(
                  buildWhen: (p, n) => p.isSending != n.isSending,
                  builder: (context, state) {
                    return InkWell(
                      onTap: state.isSending ? null : _send,
                      borderRadius: BorderRadius.circular(24.r),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        width: 46.w,
                        height: 46.w,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.secondary],
                          ),
                          borderRadius: BorderRadius.circular(24.r),
                          boxShadow: value.text.trim().isNotEmpty
                              ? [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.5,
                                    ),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                        child: state.isSending
                            ? Padding(
                                padding: EdgeInsets.all(13.w),
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                Icons.send_rounded,
                                color: Colors.white.withValues(
                                  alpha: value.text.trim().isEmpty ? 0.45 : 1.0,
                                ),
                                size: 20.sp,
                              ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Small icon button used in the assistant app bar.
class _TopBarAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _TopBarAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 6.w),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          padding: EdgeInsets.all(7.w),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.55)),
          ),
          child: Icon(icon, size: 17.sp, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
