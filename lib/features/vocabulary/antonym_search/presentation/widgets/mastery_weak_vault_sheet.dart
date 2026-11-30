import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vowl/core/presentation/widgets/scale_button.dart';
import 'package:vowl/core/theme/app_colors.dart';
import 'package:vowl/core/utils/locale_service.dart';
import 'package:vowl/features/vocabulary/antonym_search/data/datasources/antonym_weak_pair_vault.dart';
import 'package:vowl/features/vocabulary/antonym_search/presentation/widgets/mastery_weak_drill_view.dart';

/// Interactive review modal showing missed opposite pairs with audio and drill mode.
class MasteryWeakVaultSheet extends StatefulWidget {
  final List<WeakOppositeEntry> entries;
  final AntonymWeakPairVault vault;
  final bool isTileVoiceEnabled;
  final Color primaryColor;
  final ValueChanged<String> onSpeakPair;
  final void Function(String left, String right) onDismissPair;

  const MasteryWeakVaultSheet({
    super.key,
    required this.entries,
    required this.vault,
    required this.isTileVoiceEnabled,
    required this.primaryColor,
    required this.onSpeakPair,
    required this.onDismissPair,
  });

  @override
  State<MasteryWeakVaultSheet> createState() => _MasteryWeakVaultSheetState();
}

class _MasteryWeakVaultSheetState extends State<MasteryWeakVaultSheet> {
  bool _isDrillMode = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.78;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
          child: SingleChildScrollView(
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
                SizedBox(height: 12.h),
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
                if (_isDrillMode && widget.entries.isNotEmpty)
                  MasteryWeakDrillView(
                    entries: widget.entries,
                    vault: widget.vault,
                    isTileVoiceEnabled: widget.isTileVoiceEnabled,
                    primaryColor: widget.primaryColor,
                    onBackToList: () => setState(() => _isDrillMode = false),
                    onFinished: () => Navigator.of(context).pop(),
                  )
                else ...[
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
                  if (widget.entries.isEmpty)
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
                  else ...[
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: widget.entries.length,
                      separatorBuilder: (_, _) => SizedBox(height: 8.h),
                      itemBuilder: (context, index) {
                        final item = widget.entries[index];
                        return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 10.h,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.slate800
                                : AppColors.slate50,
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
                                onTap: () => widget.onSpeakPair(
                                  '${item.left} and ${item.right}',
                                ),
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
                                  widget.onDismissPair(item.left, item.right);
                                  if (widget.entries.length <= 1) {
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
                    SizedBox(height: 14.h),
                    FilledButton.icon(
                      onPressed: () => setState(() => _isDrillMode = true),
                      icon: Icon(Icons.play_arrow_rounded, size: 20.r),
                      label: Text(
                        context.tr(
                          'antonym_search_ui.mastery_vault_practice_btn',
                          fallback: 'Practice these',
                        ),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: Size(double.infinity, 48.h),
                        backgroundColor: widget.primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
