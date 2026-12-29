import 'dart:collection';

import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/node_region.dart';
import 'package:fl_clash/providers/state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RegionDataSource extends Notifier<Map<String, NodeRegionResult>> {
  final Map<String, NodeRegionResult> _results = {};

  @override
  Map<String, NodeRegionResult> build() {
    return const <String, NodeRegionResult>{};
  }

  void setResult(NodeRegionResult result) {
    if (_results[result.proxyName] == result) {
      return;
    }
    _results[result.proxyName] = result;
    _publish();
  }

  void clear() {
    if (_results.isEmpty) {
      return;
    }
    _results.clear();
    _publish();
  }

  void _publish() {
    if (!ref.mounted) {
      return;
    }
    state = UnmodifiableMapView(_results);
  }
}

final regionDataSourceProvider =
    NotifierProvider<RegionDataSource, Map<String, NodeRegionResult>>(
      RegionDataSource.new,
    );

class PendingRegionChecks extends Notifier<Map<String, DelayTestPhase>> {
  final Map<String, DelayTestPhase> _phases = {};

  @override
  Map<String, DelayTestPhase> build() {
    return const <String, DelayTestPhase>{};
  }

  void queue(Iterable<String> proxyNames) {
    if (proxyNames.isEmpty) {
      return;
    }
    for (final name in proxyNames) {
      _phases[name] = DelayTestPhase.queued;
    }
    _publish();
  }

  void start(String proxyName) {
    _phases[proxyName] = DelayTestPhase.running;
    _publish();
  }

  void finish(String proxyName) {
    if (_phases.remove(proxyName) != null) {
      _publish();
    }
  }

  void clear() {
    if (_phases.isEmpty) {
      return;
    }
    _phases.clear();
    _publish();
  }

  void _publish() {
    if (!ref.mounted) {
      return;
    }
    state = UnmodifiableMapView(_phases);
  }
}

final pendingRegionChecksProvider =
    NotifierProvider<PendingRegionChecks, Map<String, DelayTestPhase>>(
      PendingRegionChecks.new,
    );

class RegionCheckingGroups extends Notifier<Set<String>> {
  final Map<String, int> _tokens = {};
  int _nextToken = 0;

  @override
  Set<String> build() {
    return const <String>{};
  }

  int? start(String groupName) {
    if (!ref.mounted || state.contains(groupName)) {
      return null;
    }
    final token = ++_nextToken;
    _tokens[groupName] = token;
    state = {...state, groupName};
    return token;
  }

  void stop(String groupName, int token) {
    if (!ref.mounted || _tokens[groupName] != token) {
      return;
    }
    _tokens.remove(groupName);
    state = {...state}..remove(groupName);
  }

  void clear() {
    if (!ref.mounted || state.isEmpty) {
      return;
    }
    _tokens.clear();
    state = const <String>{};
  }
}

final regionCheckingGroupsProvider =
    NotifierProvider<RegionCheckingGroups, Set<String>>(
      RegionCheckingGroups.new,
    );

final currentGroupRegionCheckingProvider = Provider.autoDispose<bool>((ref) {
  final currentGroupName = ref.watch(
    proxiesTabControllerStateProvider.select((state) => state.currentGroupName),
  );
  return ref.watch(
    regionCheckingGroupsProvider.select(
      (state) => state.contains(currentGroupName),
    ),
  );
});

final nodeRegionProvider =
    Provider.autoDispose.family<NodeRegionResult?, String>((ref, proxyName) {
      final effectiveProxyName = ref.watch(
        realSelectedProxyStateProvider(
          proxyName,
        ).select((state) => state.proxyName),
      );
      return ref.watch(
        regionDataSourceProvider.select((state) => state[effectiveProxyName]),
      );
    });

final regionCheckPhaseProvider =
    Provider.autoDispose.family<DelayTestPhase?, String>((ref, proxyName) {
      final effectiveProxyName = ref.watch(
        realSelectedProxyStateProvider(
          proxyName,
        ).select((state) => state.proxyName),
      );
      return ref.watch(
        pendingRegionChecksProvider.select(
          (state) => state[effectiveProxyName],
        ),
      );
    });
