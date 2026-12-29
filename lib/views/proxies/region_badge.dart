import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProxyRegionBadge extends ConsumerWidget {
  const ProxyRegionBadge({
    super.key,
    required this.proxy,
    required this.testUrl,
    this.margin = EdgeInsets.zero,
  });

  final Proxy proxy;
  final String? testUrl;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phase = ref.watch(regionCheckPhaseProvider(proxy.name));
    final result = ref.watch(nodeRegionProvider(proxy.name));
    if (phase == null && result == null) {
      return const SizedBox.shrink();
    }
    final slot = globalState.measure.textHeight(AppTextStyle.footnote);
    final Widget content;
    if (phase != null) {
      content = SizedBox(
        height: slot,
        width: slot,
        child: ActivityIndicator(size: slot),
      );
    } else {
      final resolved = result!;
      final (label, background, foreground) = _badgeStyle(context, resolved);
      content = HoverTooltip(
        message: _tooltipMessage(context, resolved),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            ref
                .read(proxiesActionProvider.notifier)
                .proxyRegionCheck(proxy, testUrl);
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 64),
            child: SizedBox(
              height: slot,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: background,
                  shape: AppShape.xs,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.caption2
                          .of(context, emphasized: true)
                          .copyWith(color: foreground, height: 1.0),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Padding(padding: margin, child: content);
  }
}

(String, Color, Color) _badgeStyle(
  BuildContext context,
  NodeRegionResult result,
) {
  final colorScheme = context.colorScheme;
  final appLocalizations = context.appLocalizations;
  if (result.isCN) {
    return (appLocalizations.regionCn, colorScheme.error, colorScheme.onError);
  }
  if (result.isUnavailable) {
    return (
      result.region ?? appLocalizations.regionCn,
      colorScheme.error,
      colorScheme.onError,
    );
  }
  if (result.isHkMo) {
    return (
      result.region!,
      colorScheme.warning.withValues(alpha: 0.18),
      colorScheme.warning,
    );
  }
  return switch (result.status) {
    NodeRegionStatus.ok => (
      result.region ?? '--',
      colorScheme.success.withValues(alpha: 0.14),
      colorScheme.success,
    ),
    NodeRegionStatus.unknown => (
      '--',
      colorScheme.surfaceContainerHighest,
      colorScheme.onSurfaceVariant.opacity80,
    ),
    NodeRegionStatus.timeout => (
      appLocalizations.timeout,
      colorScheme.warning.withValues(alpha: 0.14),
      colorScheme.warning,
    ),
    NodeRegionStatus.failed => (
      appLocalizations.regionCheckFailed,
      colorScheme.error.withValues(alpha: 0.14),
      colorScheme.error,
    ),
  };
}

String _tooltipMessage(BuildContext context, NodeRegionResult result) {
  final appLocalizations = context.appLocalizations;
  final sources = <String>[
    if (result.geminiRegion != null)
      'Gemini: ${result.geminiRegion}'
    else if (result.geminiUnsupported)
      'Gemini: ${appLocalizations.regionCn}',
    if (result.youtubeRegion != null) 'YouTube: ${result.youtubeRegion}',
  ];
  final parts = <String>[
    if (result.isHkMo) appLocalizations.regionHkMoTip,
    if (sources.isNotEmpty) sources.join(' · '),
  ];
  if (parts.isEmpty) {
    return appLocalizations.checkRegion;
  }
  return parts.join('\n');
}
