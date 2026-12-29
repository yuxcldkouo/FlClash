import 'package:fl_clash/models/models.dart';
import 'package:freezed_annotation/freezed_annotation.dart'
    show EqualUnmodifiableListView;

import 'compute.dart';
import 'proxy_country.dart';
import 'string.dart';

typedef CountryCount = ({String code, int count});

const _builtinPolicyTypes = {
  'Direct',
  'Reject',
  'RejectDrop',
  'Pass',
  'PassRule',
  'Rematch',
  'Compatible',
  'Dns',
};

String _proxyCountryCode({
  required Proxy proxy,
  required List<Group> allGroups,
  required Map<String, NodeRegionResult> regionMap,
}) {
  if (_builtinPolicyTypes.contains(proxy.type)) {
    return unknownCountryCode;
  }
  final isNestedGroup = allGroups.getGroup(proxy.name) != null;
  return resolveProxyCountry(
    proxyName: proxy.name,
    probeResult: isNestedGroup ? null : regionMap[proxy.name],
  );
}

List<CountryCount> collectCountryCounts({
  required List<Group> groups,
  required List<Group> allGroups,
  required Map<String, NodeRegionResult> regionMap,
}) {
  final counts = <String, int>{};
  for (final group in groups) {
    for (final proxy in group.all) {
      final code = _proxyCountryCode(
        proxy: proxy,
        allGroups: allGroups,
        regionMap: regionMap,
      );
      counts[code] = (counts[code] ?? 0) + 1;
    }
  }
  final entries = counts.entries
      .map((entry) => (code: entry.key, count: entry.value))
      .toList();
  entries.sort((a, b) {
    if (a.code == unknownCountryCode && b.code != unknownCountryCode) {
      return 1;
    }
    if (b.code == unknownCountryCode && a.code != unknownCountryCode) {
      return -1;
    }
    final byCount = b.count.compareTo(a.count);
    return byCount != 0 ? byCount : a.code.compareTo(b.code);
  });
  return entries;
}

String? effectiveSelectedCountry(
  String? selectedCountry,
  List<CountryCount> counts,
) {
  if (selectedCountry == null) {
    return null;
  }
  return counts.any((item) => item.code == selectedCountry)
      ? selectedCountry
      : null;
}

List<Group> computeCountryFilter({
  required List<Group> groups,
  required List<Group> allGroups,
  required Map<String, NodeRegionResult> regionMap,
  required String? selectedCountry,
  required bool dropEmptyGroups,
}) {
  if (selectedCountry == null) {
    return groups;
  }
  final filtered = <Group>[];
  for (final group in groups) {
    final matched = <Proxy>[];
    for (final proxy in group.all) {
      final code = _proxyCountryCode(
        proxy: proxy,
        allGroups: allGroups,
        regionMap: regionMap,
      );
      if (code == selectedCountry) {
        matched.add(proxy);
      }
    }
    if (matched.isEmpty && dropEmptyGroups) {
      continue;
    }
    filtered.add(
      group.copyWith(all: EqualUnmodifiableListView<Proxy>(matched)),
    );
  }
  return EqualUnmodifiableListView<Group>(filtered);
}

List<Group> computePinAliveProxies({
  required List<Group> groups,
  required List<Group> allGroups,
  required DelayMap delayMap,
  required Map<String, String> selectedMap,
  required String defaultTestUrl,
}) {
  if (delayMap.isEmpty) {
    return groups;
  }
  final result = <Group>[];
  for (final group in groups) {
    final testUrl = group.testUrl.takeFirstValid([defaultTestUrl]);
    final delays = delayMap[testUrl];
    final alive = <Proxy>[];
    final rest = <Proxy>[];
    for (final proxy in group.all) {
      final int? delay;
      if (_builtinPolicyTypes.contains(proxy.type)) {
        delay = null;
      } else if (allGroups.getGroup(proxy.name) != null) {
        final resolved = computeProxyDelayState(
          proxyName: proxy.name,
          testUrl: testUrl,
          groups: allGroups,
          selectedMap: selectedMap,
          delayMap: delayMap,
        );
        delay = resolved.delay;
      } else {
        delay = delays?[proxy.name];
      }
      if (delay != null && delay > 0) {
        alive.add(proxy);
      } else {
        rest.add(proxy);
      }
    }
    if (alive.isEmpty || rest.isEmpty) {
      result.add(group);
      continue;
    }
    result.add(
      group.copyWith(
        all: EqualUnmodifiableListView<Proxy>([...alive, ...rest]),
      ),
    );
  }
  return EqualUnmodifiableListView<Group>(result);
}
