import 'package:flutter/foundation.dart';

enum NodeRegionStatus { ok, unknown, timeout, failed }

@immutable
class NodeRegionResult {
  const NodeRegionResult({
    required this.proxyName,
    required this.status,
    this.region,
    this.geminiRegion,
    this.youtubeRegion,
    this.geminiUnsupported = false,
    this.checkedAt,
  });

  final String proxyName;
  final NodeRegionStatus status;
  final String? region;
  final String? geminiRegion;
  final String? youtubeRegion;
  final bool geminiUnsupported;
  final DateTime? checkedAt;

  bool get isCN =>
      (status == NodeRegionStatus.ok && region == 'CN') ||
      (geminiUnsupported && region == null);

  bool get isUnavailable => isCN || geminiUnsupported;

  bool get isHkMo =>
      !isUnavailable &&
      status == NodeRegionStatus.ok &&
      (region == 'HK' || region == 'MO');

  bool get hasResolvedRegion =>
      status == NodeRegionStatus.ok && region != null && region!.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is NodeRegionResult &&
      other.proxyName == proxyName &&
      other.status == status &&
      other.region == region &&
      other.geminiRegion == geminiRegion &&
      other.youtubeRegion == youtubeRegion &&
      other.geminiUnsupported == geminiUnsupported &&
      other.checkedAt == checkedAt;

  @override
  int get hashCode => Object.hash(
    proxyName,
    status,
    region,
    geminiRegion,
    youtubeRegion,
    geminiUnsupported,
    checkedAt,
  );

  @override
  String toString() =>
      'NodeRegionResult($proxyName, ${status.name}, region: $region, '
      'gemini: $geminiRegion, youtube: $youtubeRegion)';
}
