/// Countries in their own language, so no translation is needed.
const countries = {
  'TJ': 'Тоҷикистон', 'RU': 'Россия', 'KZ': 'Қазақстан', 'UZ': 'Oʻzbekiston',
  'KG': 'Кыргызстан', 'TM': 'Türkmenistan', 'AF': 'افغانستان', 'IR': 'ایران',
  'CN': '中国', 'AZ': 'Azərbaycan', 'AM': 'Հայաստան', 'GE': 'საქართველო',
  'BY': 'Беларусь', 'UA': 'Україна', 'MD': 'Moldova', 'MN': 'Монгол Улс',
  'TR': 'Türkiye', 'PK': 'پاکستان', 'IN': 'India', 'BD': 'বাংলাদেশ',
  'AE': 'الإمارات', 'SA': 'السعودية', 'EG': 'مصر', 'NG': 'Nigeria',
  'KE': 'Kenya', 'ZA': 'South Africa', 'GB': 'United Kingdom', 'US': 'United States',
  'CA': 'Canada', 'AU': 'Australia', 'DE': 'Deutschland', 'FR': 'France',
  'ES': 'España', 'IT': 'Italia', 'PL': 'Polska', 'BR': 'Brasil',
  'MX': 'México', 'JP': '日本', 'KR': '대한민국', 'TH': 'ไทย',
  'VN': 'Việt Nam', 'ID': 'Indonesia', 'MY': 'Malaysia', 'PH': 'Pilipinas',
};

String countryName(String code) => countries[code] ?? '🌍';

String flag(String code) => countries.containsKey(code)
    ? String.fromCharCodes(code.codeUnits.map((c) => 0x1F1E6 + c - 65))
    : '🌍';
