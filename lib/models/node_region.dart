import 'package:flutter/foundation.dart';

enum NodeRegionStatus { ok, unknown, timeout, failed }

@immutable
class NodeRegionResult {
  const NodeRegionResult({
    required this.proxyName,
    required this.status,
    this.region,
    this.checkedAt,
  });

  final String proxyName;
  final NodeRegionStatus status;
  final String? region;
  final DateTime? checkedAt;

  bool get isCN => status == NodeRegionStatus.ok && region == 'CN';

  @override
  bool operator ==(Object other) =>
      other is NodeRegionResult &&
      other.proxyName == proxyName &&
      other.status == status &&
      other.region == region &&
      other.checkedAt == checkedAt;

  @override
  int get hashCode => Object.hash(proxyName, status, region, checkedAt);

  @override
  String toString() =>
      'NodeRegionResult($proxyName, ${status.name}, region: $region)';
}
