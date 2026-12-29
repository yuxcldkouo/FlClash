import 'dart:async';

import 'package:fl_clash/common/preferences.dart';
import 'package:fl_clash/common/proxy_filter.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/node_region.dart';
import 'package:fl_clash/providers/state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PinAliveProxies extends Notifier<bool> {
  bool _userChanged = false;

  @override
  bool build() {
    unawaited(_load());
    return false;
  }

  Future<void> _load() async {
    final saved = await preferences.getPinAliveProxies();
    if (!ref.mounted || _userChanged || saved == state) {
      return;
    }
    state = saved;
  }

  void toggle() {
    if (!ref.mounted) {
      return;
    }
    _userChanged = true;
    state = !state;
    unawaited(preferences.setPinAliveProxies(state));
  }
}

final pinAliveProxiesProvider = NotifierProvider<PinAliveProxies, bool>(
  PinAliveProxies.new,
);

class SelectedProxyCountry extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? code) {
    if (!ref.mounted || state == code) {
      return;
    }
    state = code;
  }

  void clear() => select(null);
}

final selectedProxyCountryProvider =
    NotifierProvider<SelectedProxyCountry, String?>(SelectedProxyCountry.new);

final tabCountryCountsProvider = Provider.autoDispose<List<CountryCount>>((
  ref,
) {
  final groups = ref.watch(
    visibleGroupsStateProvider.select((state) => state.value),
  );
  if (groups.isEmpty) {
    return const [];
  }
  final currentGroupName = ref.watch(
    proxiesTabStateProvider.select((state) => state.currentGroupName),
  );
  final currentGroup =
      groups.getGroup(currentGroupName ?? '') ?? groups.first;
  return collectCountryCounts(
    groups: [currentGroup],
    allGroups: ref.watch(groupsProvider),
    regionMap: ref.watch(regionDataSourceProvider),
  );
});

final listCountryCountsProvider = Provider.autoDispose<List<CountryCount>>((
  ref,
) {
  final groups = ref.watch(
    visibleGroupsStateProvider.select((state) => state.value),
  );
  if (groups.isEmpty) {
    return const [];
  }
  return collectCountryCounts(
    groups: groups,
    allGroups: ref.watch(groupsProvider),
    regionMap: ref.watch(regionDataSourceProvider),
  );
});

final effectiveTabCountryProvider = Provider.autoDispose<String?>((ref) {
  return effectiveSelectedCountry(
    ref.watch(selectedProxyCountryProvider),
    ref.watch(tabCountryCountsProvider),
  );
});

final effectiveListCountryProvider = Provider.autoDispose<String?>((ref) {
  return effectiveSelectedCountry(
    ref.watch(selectedProxyCountryProvider),
    ref.watch(listCountryCountsProvider),
  );
});

final displayTabGroupsProvider = Provider.autoDispose<List<Group>>((ref) {
  var groups = ref.watch(
    proxiesTabStateProvider.select((state) => state.groups),
  );
  final allGroups = ref.watch(groupsProvider);
  final selectedCountry = ref.watch(effectiveTabCountryProvider);
  if (selectedCountry != null) {
    groups = computeCountryFilter(
      groups: groups,
      allGroups: allGroups,
      regionMap: ref.watch(regionDataSourceProvider),
      selectedCountry: selectedCountry,
      dropEmptyGroups: false,
    );
  }
  if (ref.watch(pinAliveProxiesProvider)) {
    groups = computePinAliveProxies(
      groups: groups,
      allGroups: allGroups,
      delayMap: ref.watch(delaysAtLastTestBatchProvider),
      selectedMap: ref.watch(selectedMapProvider),
      defaultTestUrl: ref.watch(realTestUrlProvider()),
    );
  }
  return groups;
});

final displayListGroupsProvider = Provider.autoDispose<List<Group>>((ref) {
  var groups = ref.watch(
    proxiesListStateProvider.select((state) => state.groups),
  );
  final allGroups = ref.watch(groupsProvider);
  final selectedCountry = ref.watch(effectiveListCountryProvider);
  if (selectedCountry != null) {
    groups = computeCountryFilter(
      groups: groups,
      allGroups: allGroups,
      regionMap: ref.watch(regionDataSourceProvider),
      selectedCountry: selectedCountry,
      dropEmptyGroups: true,
    );
  }
  if (ref.watch(pinAliveProxiesProvider)) {
    groups = computePinAliveProxies(
      groups: groups,
      allGroups: allGroups,
      delayMap: ref.watch(delaysAtLastTestBatchProvider),
      selectedMap: ref.watch(selectedMapProvider),
      defaultTestUrl: ref.watch(realTestUrlProvider()),
    );
  }
  return groups;
});
