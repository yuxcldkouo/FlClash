import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';

import 'unfold.dart';

class ProxyGroupActions extends StatelessWidget {
  const ProxyGroupActions({
    super.key,
    required this.isExpand,
    required this.unfold,
    required this.isDelayTesting,
    required this.isRegionChecking,
    required this.groupType,
    required this.onScrollToSelected,
    required this.onDelayTest,
    required this.onRegionCheck,
    required this.onToggle,
  });

  final bool isExpand;
  final Animation<double> unfold;
  final bool isDelayTesting;
  final bool isRegionChecking;
  final String groupType;
  final VoidCallback onScrollToSelected;
  final VoidCallback onDelayTest;
  final VoidCallback onRegionCheck;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return TonalButtonTheme(
      size: TonalButtonSize.compact,
      child: Row(
        children: [
          if (isExpand)
            TonalButtonGroup(
              size: TonalButtonSize.compact,
              children: [
                IconButton(
                  tooltip: context.appLocalizations.scrollToSelected,
                  onPressed: onScrollToSelected,
                  iconSize: 19,
                  icon: const GlyphIcon(AppGlyphs.locate),
                ),
                IconButton(
                  tooltip: context.appLocalizations.delayTest,
                  onPressed: isDelayTesting ? null : onDelayTest,
                  icon: isDelayTesting
                      ? const ActivityIndicator(size: 24)
                      : const GlyphIcon(AppGlyphs.bolt),
                ),
                IconButton(
                  tooltip: context.appLocalizations.checkRegion,
                  onPressed: isRegionChecking ? null : onRegionCheck,
                  icon: isRegionChecking
                      ? const ActivityIndicator(size: 24)
                      : const GlyphIcon(AppGlyphs.radar),
                ),
              ],
            )
          else
            Text(
              groupType,
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .toLight,
            ),
          const SizedBox(width: 6),
          ElasticPress(
            child: IconButton(
              tooltip: isExpand
                  ? context.appLocalizations.showLess
                  : context.appLocalizations.showMore,
              onPressed: onToggle,
              icon: RotationTransition(
                turns: unfold.drive(UnfoldMotion.chevronTurns),
                child: const GlyphIcon(Glyphs.caretDown, fill: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
