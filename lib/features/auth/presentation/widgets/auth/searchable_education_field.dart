import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../core/localization/locale_keys.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../data/models/education_models.dart';

class SearchableDropdownItem<T> {
  final T value;
  final String primaryLabel;
  final String? secondaryLabel;
  final String searchText;
  final bool isPinned;
  final bool isPending;

  const SearchableDropdownItem({
    required this.value,
    required this.primaryLabel,
    this.secondaryLabel,
    required this.searchText,
    this.isPinned = false,
    this.isPending = false,
  });
}

class SearchableEducationField<T> extends StatelessWidget {
  final String label;
  final String hintText;
  final IconData icon;
  final T? selectedValue;
  final String? selectedDisplayText;
  final bool selectedIsPending;
  final List<SearchableDropdownItem<T>> items;
  final ValueChanged<T> onSelected;
  final VoidCallback? onAddNew;
  final String? addNewLabel;
  final bool isLoading;
  final bool isEnabled;
  final bool searchable;
  final String? errorText;

  const SearchableEducationField({
    super.key,
    required this.label,
    required this.hintText,
    required this.icon,
    required this.selectedValue,
    required this.selectedDisplayText,
    this.selectedIsPending = false,
    required this.items,
    required this.onSelected,
    this.onAddNew,
    this.addNewLabel,
    this.isLoading = false,
    this.isEnabled = true,
    this.searchable = true,
    this.errorText,
  });

  Future<void> _openPicker(BuildContext context) async {
    if (!isEnabled || isLoading) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _SearchablePickerSheet<T>(
        title: label,
        items: items,
        selectedValue: selectedValue,
        searchable: searchable,
        addNewLabel: addNewLabel ?? LocaleKeys.eduAddNew.tr(),
        onAddNew: onAddNew == null
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                onAddNew!.call();
              },
        onSelect: (val) {
          Navigator.of(sheetContext).pop();
          onSelected(val);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasSelection =
        selectedDisplayText != null && selectedDisplayText!.trim().isNotEmpty;
    final hasError = errorText != null && errorText!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: isEnabled && !isLoading ? () => _openPicker(context) : null,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: isEnabled
                  ? AppColors.surface
                  : AppColors.surface.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: hasError
                    ? AppColors.error
                    : hasSelection
                        ? AppColors.primaryLight.withValues(alpha: 0.7)
                        : AppColors.border,
                width: hasError ? 1.4 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: isEnabled
                      ? AppColors.textSecondary
                      : AppColors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: isLoading
                      ? Text(
                          LocaleKeys.eduLoading.tr(),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        )
                      : Text(
                          hasSelection ? selectedDisplayText! : hintText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: hasSelection
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                            fontSize: 14,
                            fontWeight: hasSelection
                                ? FontWeight.w500
                                : FontWeight.normal,
                          ),
                        ),
                ),
                if (selectedIsPending) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.tertiary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.tertiary.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      LocaleKeys.eduPendingBadge.tr(),
                      style: const TextStyle(
                        color: AppColors.tertiaryLight,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                if (isLoading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primaryLight,
                    ),
                  )
                else
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: isEnabled
                        ? AppColors.textSecondary
                        : AppColors.textMuted,
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 14),
            child: Text(
              errorText!,
              style: const TextStyle(
                color: AppColors.error,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
      ],
    );
  }
}

class _SearchablePickerSheet<T> extends StatefulWidget {
  final String title;
  final List<SearchableDropdownItem<T>> items;
  final T? selectedValue;
  final bool searchable;
  final String addNewLabel;
  final VoidCallback? onAddNew;
  final ValueChanged<T> onSelect;

  const _SearchablePickerSheet({
    required this.title,
    required this.items,
    required this.selectedValue,
    required this.searchable,
    required this.addNewLabel,
    required this.onAddNew,
    required this.onSelect,
  });

  @override
  State<_SearchablePickerSheet<T>> createState() =>
      _SearchablePickerSheetState<T>();
}

class _SearchablePickerSheetState<T> extends State<_SearchablePickerSheet<T>> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SearchableDropdownItem<T>> get _filteredItems {
    if (_query.trim().isEmpty) return widget.items;
    final normQueryEn = EducationNormalizer.normalizeEn(_query);
    final normQueryAr = EducationNormalizer.normalizeAr(_query);

    return widget.items.where((item) {
      final hayEn = EducationNormalizer.normalizeEn(item.searchText);
      final hayAr = EducationNormalizer.normalizeAr(item.searchText);
      return hayEn.contains(normQueryEn) || hayAr.contains(normQueryAr);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredItems;
    final maxHeight = MediaQuery.of(context).size.height * 0.78;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 12,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.border),
          left: BorderSide(color: AppColors.border),
          right: BorderSide(color: AppColors.border),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          if (widget.searchable)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: TextField(
                controller: _searchController,
                autofocus: false,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: LocaleKeys.eduSearchHint.tr(),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.textSecondary,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear_rounded,
                            color: AppColors.textSecondary,
                            size: 18,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.primaryLight),
                  ),
                ),
                onChanged: (val) => setState(() => _query = val),
              ),
            ),
          if (widget.onAddNew != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: InkWell(
                onTap: widget.onAddNew,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.primaryLight.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.add_circle_outline_rounded,
                        color: AppColors.primaryLight,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.addNewLabel,
                          style: const TextStyle(
                            color: AppColors.primaryLight,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Flexible(
            child: filtered.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 28,
                    ),
                    child: Text(
                      LocaleKeys.eduNoResults.tr(),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.5,
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final isSelected = item.value == widget.selectedValue;
                      return Material(
                        color: isSelected
                            ? AppColors.primary.withValues(alpha: 0.2)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: () => widget.onSelect(item.value),
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                if (item.isPinned) ...[
                                  const Icon(
                                    Icons.star_rounded,
                                    color: AppColors.tertiaryLight,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.primaryLabel,
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: isSelected || item.isPinned
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      if (item.secondaryLabel != null) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          item.secondaryLabel!,
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (item.isPending) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.tertiary
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      LocaleKeys.eduPendingBadge.tr(),
                                      style: const TextStyle(
                                        color: AppColors.tertiaryLight,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                                if (isSelected) ...[
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.primaryLight,
                                    size: 18,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
