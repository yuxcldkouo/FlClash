import 'package:fl_clash/common/proxy_country.dart';
import 'package:fl_clash/common/proxy_filter.dart';
import 'package:fl_clash/core/service_probe.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

Proxy _proxy(String name, {String type = 'Shadowsocks'}) =>
    Proxy(name: name, type: type);

Group _group(String name, List<Proxy> proxies, {String? testUrl}) =>
    Group(type: GroupType.Selector, all: proxies, name: name, testUrl: testUrl);

void main() {
  group('parseCountryFromProxyName', () {
    test('checks HK, MO and TW before CN to avoid misclassifying regions', () {
      expect(parseCountryFromProxyName('中国香港 01'), 'HK');
      expect(parseCountryFromProxyName('中国台湾 台北'), 'TW');
      expect(parseCountryFromProxyName('中国澳门 专线'), 'MO');
      expect(parseCountryFromProxyName('中国回国 01'), 'CN');
    });

    test('parses letter-bounded ISO codes and ignores CN2 and protocols', () {
      expect(parseCountryFromProxyName('JP01'), 'JP');
      expect(parseCountryFromProxyName('SG_1'), 'SG');
      expect(parseCountryFromProxyName('CN2-GIA-01'), isNull);
      expect(parseCountryFromProxyName('美国 CN2 GIA'), 'US');
      expect(
        parseCountryFromProxyName('SS-TLS-TCP-UDP-IPLC-IEPL-BGP-GIA-PLUS'),
        isNull,
      );
      expect(parseCountryFromProxyName('DIRECT'), isNull);
      expect(parseCountryFromProxyName('REJECT'), isNull);
    });

    test('extracts flag emoji codes', () {
      expect(parseCountryFromProxyName('🇭🇰 专线 01'), 'HK');
      expect(parseCountryFromProxyName('🇯🇵 东京 NTT'), 'JP');
    });
  });

  group('resolveProxyCountry', () {
    test('prefers valid or CN probe result over proxy name', () {
      const okProbe = NodeRegionResult(
        proxyName: '🇭🇰 香港 01',
        status: NodeRegionStatus.ok,
        region: 'SG',
      );
      const cnProbe = NodeRegionResult(
        proxyName: '🇭🇰 香港 01',
        status: NodeRegionStatus.ok,
        geminiUnsupported: true,
      );
      expect(
        resolveProxyCountry(proxyName: '🇭🇰 香港 01', probeResult: okProbe),
        'SG',
      );
      expect(
        resolveProxyCountry(proxyName: '🇭🇰 香港 01', probeResult: cnProbe),
        'CN',
      );
    });

    test('falls back to proxy name on timeout, failed or unknown probe', () {
      for (final status in [
        NodeRegionStatus.timeout,
        NodeRegionStatus.failed,
        NodeRegionStatus.unknown,
      ]) {
        final probe = NodeRegionResult(proxyName: 'JP01', status: status);
        expect(
          resolveProxyCountry(proxyName: 'JP01', probeResult: probe),
          'JP',
        );
      }
    });
  });

  group('mergeNodeRegionChecks', () {
    test('keeps valid region when the other service times out', () {
      final fromGemini = mergeNodeRegionChecks('n1', {
        ServiceTarget.gemini: const ServiceCheck(
          ServiceProbeStatus.available,
          region: 'SG',
        ),
        ServiceTarget.youtube: const ServiceCheck(ServiceProbeStatus.timeout),
      });
      expect(fromGemini?.status, NodeRegionStatus.ok);
      expect(fromGemini?.region, 'SG');
      expect(fromGemini?.geminiRegion, 'SG');
      expect(fromGemini?.youtubeRegion, isNull);

      final fromYoutube = mergeNodeRegionChecks('n2', {
        ServiceTarget.gemini: const ServiceCheck(ServiceProbeStatus.timeout),
        ServiceTarget.youtube: const ServiceCheck(
          ServiceProbeStatus.available,
          region: 'JP',
        ),
      });
      expect(fromYoutube?.status, NodeRegionStatus.ok);
      expect(fromYoutube?.region, 'JP');
    });

    test('flags CN or gemini unsupported-region even with empty region', () {
      final cnByYoutube = mergeNodeRegionChecks('n1', {
        ServiceTarget.gemini: const ServiceCheck(
          ServiceProbeStatus.available,
          region: 'SG',
        ),
        ServiceTarget.youtube: const ServiceCheck(
          ServiceProbeStatus.unsupportedRegion,
          region: 'CN',
        ),
      });
      expect(cnByYoutube?.isCN, isTrue);
      expect(cnByYoutube?.region, 'CN');

      final geminiUnsupported = mergeNodeRegionChecks('n2', {
        ServiceTarget.gemini: const ServiceCheck(
          ServiceProbeStatus.unsupportedRegion,
        ),
        ServiceTarget.youtube: const ServiceCheck(
          ServiceProbeStatus.available,
          region: 'SG',
        ),
      });
      expect(geminiUnsupported?.isCN, isTrue);
      expect(geminiUnsupported?.youtubeRegion, 'SG');
    });

    test('marks HK/MO and preserves both sources preferring Gemini', () {
      final hk = mergeNodeRegionChecks('n1', {
        ServiceTarget.gemini: const ServiceCheck(
          ServiceProbeStatus.available,
          region: 'HK',
        ),
        ServiceTarget.youtube: const ServiceCheck(
          ServiceProbeStatus.available,
          region: 'HK',
        ),
      });
      expect(hk?.isHkMo, isTrue);
      expect(hk?.isCN, isFalse);

      final mixed = mergeNodeRegionChecks('n2', {
        ServiceTarget.gemini: const ServiceCheck(
          ServiceProbeStatus.available,
          region: 'SG',
        ),
        ServiceTarget.youtube: const ServiceCheck(
          ServiceProbeStatus.available,
          region: 'HK',
        ),
      });
      expect(mixed?.region, 'SG');
      expect(mixed?.geminiRegion, 'SG');
      expect(mixed?.youtubeRegion, 'HK');
    });
  });

  group('computePinAliveProxies', () {
    test('stably partitions alive proxies ahead without sorting by delay', () {
      const testUrl = 'https://www.gstatic.com/generate_204';
      final group = _group('Proxy', [
        _proxy('A-timeout'),
        _proxy('B-200ms'),
        _proxy('C-untested'),
        _proxy('D-50ms'),
        _proxy('E-failed'),
        _proxy('DIRECT', type: 'Direct'),
      ]);
      final pinned = computePinAliveProxies(
        groups: [group],
        allGroups: [group],
        delayMap: {
          testUrl: {
            'A-timeout': -1,
            'B-200ms': 200,
            'D-50ms': 50,
            'E-failed': -2,
          },
        },
        selectedMap: const {},
        defaultTestUrl: testUrl,
      );
      expect(pinned.single.all.map((proxy) => proxy.name).toList(), [
        'B-200ms',
        'D-50ms',
        'A-timeout',
        'C-untested',
        'E-failed',
        'DIRECT',
      ]);
    });
  });

  group('computeCountryFilter and effectiveSelectedCountry', () {
    test('excludes builtin policies and unrelated nested groups', () {
      final autoGroup = _group('Auto', [_proxy('JP01')]);
      final mainGroup = _group('Main', [
        _proxy('Auto', type: 'URLTest'),
        _proxy('DIRECT', type: 'Direct'),
        _proxy('REJECT', type: 'Reject'),
        _proxy('JP01'),
        _proxy('SG01'),
      ]);
      final filtered = computeCountryFilter(
        groups: [mainGroup],
        allGroups: [mainGroup, autoGroup],
        regionMap: const {},
        selectedCountry: 'JP',
        dropEmptyGroups: true,
      );
      expect(filtered.single.all.map((proxy) => proxy.name).toList(), ['JP01']);
    });

    test('falls back to null when selected country is absent', () {
      final counts = [(code: 'HK', count: 2), (code: 'SG', count: 1)];
      expect(effectiveSelectedCountry('JP', counts), isNull);
      expect(effectiveSelectedCountry('HK', counts), 'HK');
    });

    test('drops empty groups when dropEmptyGroups is true', () {
      final group = _group('Main', [_proxy('SG01')]);
      final dropped = computeCountryFilter(
        groups: [group],
        allGroups: [group],
        regionMap: const {},
        selectedCountry: 'JP',
        dropEmptyGroups: true,
      );
      expect(dropped, isEmpty);
    });
  });
}
