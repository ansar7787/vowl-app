import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_weak_pair_vault.dart';

/// Interactive review modal showing previously missed opposite pairs with audio.
class MasteryWeakVaultSheet extends StatelessWidget {
  final List<WeakOppositeEntry> entries;
  final ValueChanged<String> onSpeakPair;
  final void Function(String left, String right) onDismissPair;

  const MasteryWeakVaultSheet({
    super.key,
    required this.entries,
    required this.onSpeakPair,
    required this.onDismissPair,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.slate700 : AppColors.slate300,
                  borderRadius: BorderRadius.circular(999.r),
                ),
              ),
            ),
            SizedBox(height: 14.h),
            Row(
              children: [
                Icon(
                  Icons.bookmarks_rounded,
                  color: AppColors.amber500,
                  size: 20.r,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    context.tr(
                      'antonym_search_ui.mastery_vault_title',
                      fallback: 'Missed Pairs',
                    ),
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.slate900,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 20.r,
                    color: isDark ? AppColors.slate400 : AppColors.slate600,
                  ),
                  tooltip: 'Close',
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Text(
              context.tr(
                'antonym_search_ui.mastery_vault_subtitle',
                fallback:
                    'Tap to listen. Match these cleanly in the game to clear them.',
              ),
              softWrap: true,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13.5.sp,
                color: isDark ? AppColors.slate400 : AppColors.slate600,
              ),
            ),
            SizedBox(height: 14.h),
            if (entries.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 20.h),
                child: Text(
                  context.tr(
                    'antonym_search_ui.mastery_vault_empty',
                    fallback: 'No missed pairs left!',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.emerald500,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => SizedBox(height: 8.h),
                  itemBuilder: (context, index) {
                    final item = entries[index];
                    return Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.slate800 : AppColors.slate50,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: isDark
                              ? AppColors.slate700
                              : AppColors.slate200,
                        ),
                      ),
                      child: Row(
                        children: [
                          ScaleButton(
                            onTap: () =>
                                onSpeakPair('${item.left} and ${item.right}'),
                            child: SizedBox(
                              width: 40.r,
                              height: 40.r,
                              child: Icon(
                                Icons.volume_up_rounded,
                                color: AppColors.indigo500,
                                size: 20.r,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              '${item.left} ↔ ${item.right}',
                              softWrap: true,
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14.5.sp,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white
                                    : AppColors.slate900,
                              ),
                            ),
                          ),
                          SizedBox(width: 6.w),
                          TextButton(
                            onPressed: () {
                              onDismissPair(item.left, item.right);
                              if (entries.length <= 1) {
                                Navigator.of(context).pop();
                              }
                            },
                            child: Text(
                              context.tr(
                                'antonym_search_ui.mastery_vault_clear_btn',
                                fallback: 'Got it',
                              ),
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.emerald500,
                              ),
                            ),
                          ),
                        ],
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
