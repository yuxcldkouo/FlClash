import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/common/proxy_country.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CountryFilterBar extends ConsumerStatefulWidget {
  const CountryFilterBar.tab({super.key}) : _isTab = true;

  const CountryFilterBar.list({super.key}) : _isTab = false;

  final bool _isTab;

  @override
  ConsumerState<CountryFilterBar> createState() => _CountryFilterBarState();
}

class _CountryFilterBarState extends ConsumerState<CountryFilterBar> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final counts = ref.watch(
      widget._isTab ? tabCountryCountsProvider : listCountryCountsProvider,
    );
    if (counts.length < 2) {
      return const SizedBox.shrink();
    }
    final selected = ref.watch(
      widget._isTab
          ? effectiveTabCountryProvider
          : effectiveListCountryProvider,
    );
    final total = counts.fold<int>(0, (sum, item) => sum + item.count);
    final appLocalizations = context.appLocalizations;
    final items = <(String?, String)>[
      (null, '${appLocalizations.allRegions} ($total)'),
      for (final item in counts)
        (
          item.code,
          item.code == unknownCountryCode
              ? '${appLocalizations.otherRegion} (${item.count})'
              : '${item.code.countryFlagEmoji} ${item.code} (${item.count})',
        ),
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: widget._isTab ? 12 : 8),
      child: SizedBox(
        height: 32,
        child: ListView.separated(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(
            horizontal: widget._isTab ? 16 : context.listInsets.margin,
          ),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, index) {
            final (code, label) = items[index];
            final isSelected = selected == code;
            return _CountryChip(
              label: label,
              isSelected: isSelected,
              isWarning: code == 'CN',
              onPressed: () {
                ref.read(selectedProxyCountryProvider.notifier).select(code);
              },
            );
          },
        ),
      ),
    );
  }
}

class _CountryChip extends StatelessWidget {
  const _CountryChip({
    required this.label,
    required this.isSelected,
    required this.isWarning,
    required this.onPressed,
  });

  final String label;
  final bool isSelected;
  final bool isWarning;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textColor = isSelected
        ? colorScheme.onPrimary
        : isWarning
        ? colorScheme.error
        : colorScheme.onSurfaceVariant;
    return Card(
      isSelected: isSelected,
      fillsSelection: true,
      shape: AppShape.full,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      onPressed: onPressed,
      child: Center(
        child: EmojiText(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyle.footnote
              .of(context, emphasized: isSelected || isWarning)
              .copyWith(color: textColor),
        ),
      ),
    );
  }
}
