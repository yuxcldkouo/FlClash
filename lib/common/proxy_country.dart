import 'package:fl_clash/models/node_region.dart';

const unknownCountryCode = '__UNKNOWN__';

const _builtinPolicyNames = {
  'DIRECT',
  'REJECT',
  'REJECT-DROP',
  'PASS',
  'COMPATIBLE',
};

const _countryKeywords = <(String, List<String>)>[
  ('HK', ['香港', 'hong kong', 'hongkong', 'hkg']),
  ('MO', ['澳门', '澳門', 'macau', 'macao']),
  ('TW', ['台湾', '台灣', '台北', '新北', '高雄', '台中', 'taiwan', 'taipei']),
  ('SG', ['新加坡', '狮城', '獅城', 'singapore']),
  (
    'JP',
    [
      '日本',
      '东京',
      '東京',
      '大阪',
      '名古屋',
      '福冈',
      '福岡',
      '埼玉',
      '北海道',
      'japan',
      'tokyo',
      'osaka',
    ],
  ),
  (
    'US',
    [
      '美国',
      '美國',
      '洛杉矶',
      '洛杉磯',
      '圣何塞',
      '聖何塞',
      '硅谷',
      '纽约',
      '紐約',
      '西雅图',
      '西雅圖',
      '芝加哥',
      '达拉斯',
      '達拉斯',
      '凤凰城',
      '弗吉尼亚',
      '美西',
      '美东',
      'united states',
      'america',
      'los angeles',
      'san jose',
      'silicon valley',
      'new york',
      'seattle',
      'chicago',
      'dallas',
      'miami',
    ],
  ),
  ('KR', ['韩国', '韓國', '首尔', '首爾', '春川', '釜山', 'korea', 'seoul']),
  ('GB', ['英国', '英國', '伦敦', '倫敦', 'united kingdom', 'britain', 'london']),
  ('DE', ['德国', '德國', '法兰克福', '法蘭克福', '柏林', 'germany', 'frankfurt', 'berlin']),
  ('FR', ['法国', '法國', '巴黎', 'france', 'paris']),
  ('NL', ['荷兰', '荷蘭', '阿姆斯特丹', 'netherlands', 'amsterdam']),
  (
    'CA',
    [
      '加拿大',
      '多伦多',
      '多倫多',
      '温哥华',
      '溫哥華',
      '蒙特利尔',
      'canada',
      'toronto',
      'vancouver',
    ],
  ),
  (
    'AU',
    [
      '澳大利亚',
      '澳大利亞',
      '澳洲',
      '悉尼',
      '墨尔本',
      '墨爾本',
      'australia',
      'sydney',
      'melbourne',
    ],
  ),
  ('RU', ['俄罗斯', '俄羅斯', '莫斯科', '圣彼得堡', 'russia', 'moscow']),
  ('ID', ['印度尼西亚', '印尼', '雅加达', 'indonesia', 'jakarta']),
  ('IN', ['印度', '孟买', '孟買', '新德里', 'india', 'mumbai']),
  ('TR', ['土耳其', '伊斯坦布尔', 'turkey', 'turkiye', 'istanbul']),
  ('AR', ['阿根廷', 'argentina']),
  ('BR', ['巴西', '圣保罗', 'brazil', 'sao paulo']),
  ('TH', ['泰国', '泰國', '曼谷', 'thailand', 'bangkok']),
  ('VN', ['越南', '胡志明', '河内', 'vietnam']),
  ('MY', ['马来西亚', '馬來西亞', '吉隆坡', 'malaysia']),
  ('PH', ['菲律宾', '菲律賓', '马尼拉', 'philippines', 'manila']),
  ('CH', ['瑞士', '苏黎世', 'switzerland', 'zurich']),
  ('SE', ['瑞典', '斯德哥尔摩', 'sweden', 'stockholm']),
  ('NO', ['挪威', 'norway']),
  ('FI', ['芬兰', '芬蘭', '赫尔辛基', 'finland', 'helsinki']),
  ('IT', ['意大利', '義大利', '米兰', '米蘭', 'italy', 'milan']),
  ('ES', ['西班牙', '马德里', 'spain', 'madrid']),
  ('PL', ['波兰', '波蘭', '华沙', 'poland', 'warsaw']),
  ('UA', ['乌克兰', '烏克蘭', 'ukraine']),
  ('AE', ['阿联酋', '阿聯酋', '迪拜', 'dubai', 'emirates']),
  ('IL', ['以色列', 'israel']),
  ('ZA', ['南非', 'south africa']),
  ('MX', ['墨西哥', 'mexico']),
  ('NZ', ['新西兰', '新西蘭', '奥克兰', 'new zealand', 'auckland']),
  ('IE', ['爱尔兰', '愛爾蘭', '都柏林', 'ireland', 'dublin']),
  ('AT', ['奥地利', '奧地利', '维也纳', 'austria', 'vienna']),
  (
    'CN',
    [
      '中国',
      '中國',
      '大陆',
      '大陸',
      '回国',
      '回國',
      '北京',
      '上海',
      '广州',
      '廣州',
      '深圳',
      '杭州',
      'china',
    ],
  ),
];

const _isoAllowlist = {
  'HK',
  'MO',
  'TW',
  'SG',
  'JP',
  'US',
  'KR',
  'GB',
  'UK',
  'DE',
  'FR',
  'NL',
  'CA',
  'AU',
  'RU',
  'TR',
  'AR',
  'BR',
  'TH',
  'VN',
  'MY',
  'PH',
  'CH',
  'SE',
  'FI',
  'ES',
  'UA',
  'AE',
  'IL',
  'ZA',
  'MX',
  'NZ',
  'CN',
};

final _isoTokenPattern = RegExp(r'(?<![A-Za-z])([A-Za-z]{2})(?![A-Za-z])');

String? _extractFlagEmojiCode(String name) {
  const regionalA = 0x1F1E6;
  const regionalZ = 0x1F1FF;
  final runes = name.runes.toList(growable: false);
  for (var i = 0; i < runes.length - 1; i++) {
    final first = runes[i];
    final second = runes[i + 1];
    if (first >= regionalA &&
        first <= regionalZ &&
        second >= regionalA &&
        second <= regionalZ) {
      return String.fromCharCodes([
        first - regionalA + 0x41,
        second - regionalA + 0x41,
      ]);
    }
  }
  return null;
}

String? _extractIsoToken(String name) {
  String? cnFallback;
  for (final match in _isoTokenPattern.allMatches(name)) {
    var code = match.group(1)!.toUpperCase();
    if (!_isoAllowlist.contains(code)) {
      continue;
    }
    if (code == 'CN') {
      if (match.end < name.length && name.codeUnitAt(match.end) == 0x32) {
        continue;
      }
      cnFallback ??= 'CN';
      continue;
    }
    if (code == 'UK') {
      code = 'GB';
    }
    return code;
  }
  return cnFallback;
}

String? parseCountryFromProxyName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty || _builtinPolicyNames.contains(trimmed.toUpperCase())) {
    return null;
  }
  final flagCode = _extractFlagEmojiCode(trimmed);
  if (flagCode != null) {
    return flagCode;
  }
  final lower = trimmed.toLowerCase();
  for (final (code, keywords) in _countryKeywords) {
    for (final keyword in keywords) {
      if (lower.contains(keyword)) {
        return code;
      }
    }
  }
  return _extractIsoToken(trimmed);
}

String resolveProxyCountry({
  required String proxyName,
  NodeRegionResult? probeResult,
}) {
  if (probeResult != null) {
    if (probeResult.isCN) {
      return 'CN';
    }
    if (probeResult.hasResolvedRegion) {
      return probeResult.region!;
    }
  }
  return parseCountryFromProxyName(proxyName) ?? unknownCountryCode;
}
