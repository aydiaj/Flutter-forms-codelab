import 'dart:convert';

enum TextScript { any, latin, arabic, arabicOrLatin }

enum ValidationLanguage { en, ar }

enum PasswordStrength { veryWeak, weak, fair, strong, veryStrong }

typedef Check<T> = bool Function(T value);
typedef FieldRule<T> = String? Function(T? value);

/// Stateless, null-safe predicates. Unless explicitly stated, null is invalid.
abstract final class Validator {
  static final _letter = RegExp(r'\p{L}', unicode: true);
  static final _mark = RegExp(r'\p{M}', unicode: true);
  static final _unicodeDigit = RegExp(r'\p{Nd}', unicode: true);
  static final _upper = RegExp(r'\p{Lu}', unicode: true);
  static final _lower = RegExp(r'\p{Ll}', unicode: true);
  static final _punctOrSymbol = RegExp(
    r'[\p{P}\p{S}]',
    unicode: true,
  );
  static final _latin = RegExp(
    r'\p{Script_Extensions=Latin}',
    unicode: true,
  );
  static final _arabic = RegExp(
    r'\p{Script_Extensions=Arabic}',
    unicode: true,
  );
  static final _space = RegExp(r'\s', unicode: true);
  static final _control = RegExp(r'\p{Cc}', unicode: true);
  static final _dangerousBidi = RegExp(
    r'[\u061C\u200E\u200F\u202A-\u202E\u2066-\u2069]',
  );

  static bool _full(String? value, RegExp pattern) {
    if (value == null || value.isEmpty) return false;
    final match = pattern.matchAsPrefix(value);
    return match != null && match.end == value.length;
  }

  static bool isNull(Object? value) => value == null;
  static bool isNotNull(Object? value) => value != null;
  static bool isEmpty(Object? value, {bool trim = true}) {
    if (value == null) return true;
    if (value is String) return (trim ? value.trim() : value).isEmpty;
    if (value is Iterable) return value.isEmpty;
    if (value is Map) return value.isEmpty;
    return false; // false and zero are real, nonempty values.
  }

  static bool isNotEmpty(Object? value, {bool trim = true}) =>
      !isEmpty(value, trim: trim);
  static bool isBlank(String? value) =>
      value == null || value.trim().isEmpty;
  static bool isNotBlank(String? value) => !isBlank(value);

  /// Valid UTF-16 encoding (including ASCII), not a restriction to non-ASCII.
  /// An empty string is well-formed Unicode. Null is invalid.
  static bool isUnicode(String? value) {
    if (value == null) return false;
    final units = value.codeUnits;
    for (var i = 0; i < units.length; i++) {
      final u = units[i];
      if (u >= 0xD800 && u <= 0xDBFF) {
        if (++i >= units.length ||
            units[i] < 0xDC00 ||
            units[i] > 0xDFFF) {
          return false;
        }
      } else if (u >= 0xDC00 && u <= 0xDFFF) {
        return false;
      }
    }
    return true;
  }

  static bool isAscii(String? value) =>
      value != null && value.codeUnits.every((u) => u <= 127);
  static bool containsNonAscii(String? value) =>
      isUnicode(value) && value!.runes.any((r) => r > 127);
  static bool containsWhitespace(String? value) =>
      value != null && _space.hasMatch(value);
  static bool hasNoWhitespace(String? value) =>
      value != null && !_space.hasMatch(value);

  static bool _letterInScript(String ch, TextScript script) {
    if (!_letter.hasMatch(ch)) return false;
    return switch (script) {
      TextScript.any => true,
      TextScript.latin => _latin.hasMatch(ch),
      TextScript.arabic => _arabic.hasMatch(ch),
      TextScript.arabicOrLatin =>
        _arabic.hasMatch(ch) || _latin.hasMatch(ch),
    };
  }

  /// Letters, optionally combining marks (e.g. Arabic diacritics). No spaces.
  static bool isAlpha(
    String? value, {
    TextScript script = TextScript.any,
    bool allowMarks = true,
  }) => _word(
    value,
    script: script,
    allowMarks: allowMarks,
    digits: false,
  );

  static bool isArabic(String? value, {bool allowSpaces = false}) =>
      allowSpaces
      ? isText(value, script: TextScript.arabic)
      : isAlpha(value, script: TextScript.arabic);
  static bool isLatin(String? value, {bool allowSpaces = false}) =>
      allowSpaces
      ? isText(value, script: TextScript.latin)
      : isAlpha(value, script: TextScript.latin);

  /// Strict ASCII A-Z and a-z, unlike Latin which includes accents.
  static bool isEnglish(String? value, {bool allowSpaces = false}) =>
      _full(
        value,
        RegExp(
          allowSpaces ? r'[A-Za-z]+(?: +[A-Za-z]+)*' : r'[A-Za-z]+',
        ),
      );

  static bool _word(
    String? value, {
    required TextScript script,
    required bool allowMarks,
    required bool digits,
    bool unicodeDigits = true,
  }) {
    if (isBlank(value) || !isUnicode(value)) return false;
    var afterLetter = false;
    for (final rune in value!.runes) {
      final ch = String.fromCharCode(rune);
      if (_letterInScript(ch, script)) {
        afterLetter = true;
      } else if (allowMarks && afterLetter && _mark.hasMatch(ch)) {
        // A combining mark must follow a letter or another allowed mark.
      } else if (digits &&
          (unicodeDigits
              ? _unicodeDigit.hasMatch(ch)
              : rune >= 48 && rune <= 57)) {
        afterLetter = false;
      } else {
        return false;
      }
    }
    return true;
  }

  static bool isAlphanumeric(
    String? value, {
    TextScript script = TextScript.any,
    bool unicodeDigits = true,
    bool allowMarks = true,
  }) => _word(
    value,
    script: script,
    allowMarks: allowMarks,
    digits: true,
    unicodeDigits: unicodeDigits,
  );
  static bool isAlphaNumeric(
    String? value, {
    TextScript script = TextScript.any,
    bool unicodeDigits = true,
    bool allowMarks = true,
  }) => isAlphanumeric(
    value,
    script: script,
    unicodeDigits: unicodeDigits,
    allowMarks: allowMarks,
  );

  /// A letter-containing text, with internal ASCII spaces by default.
  /// Digits, selected punctuation, newlines, and outer spaces are opt-in.
  static bool isText(
    String? value, {
    TextScript script = TextScript.any,
    bool allowMarks = true,
    bool allowDigits = false,
    bool unicodeDigits = true,
    bool allowLineBreaks = false,
    bool allowOuterSpaces = false,
    String allowedPunctuation = '',
  }) {
    if (isBlank(value) || !isUnicode(value)) return false;
    final text = value!;
    if (!allowOuterSpaces && text.trim() != text) return false;
    var hasLetter = false;
    var afterLetter = false;
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      if (_letterInScript(ch, script)) {
        hasLetter = afterLetter = true;
      } else if (allowMarks && afterLetter && _mark.hasMatch(ch)) {
        // Preserve letter context for consecutive diacritics.
      } else if (rune == 32 ||
          (allowLineBreaks && (rune == 10 || rune == 13))) {
        afterLetter = false;
      } else if (allowDigits &&
          (unicodeDigits
              ? _unicodeDigit.hasMatch(ch)
              : rune >= 48 && rune <= 57)) {
        afterLetter = false;
      } else if (_punctOrSymbol.hasMatch(ch) &&
          allowedPunctuation.contains(ch)) {
        afterLetter = false;
      } else {
        return false;
      }
    }
    return hasLetter;
  }

  static bool isArabicEnglishText(
    String? value, {
    bool allowDigits = false,
    String allowedPunctuation = '',
  }) => isText(
    value,
    script: TextScript.arabicOrLatin,
    allowDigits: allowDigits,
    allowedPunctuation: allowedPunctuation,
  );

  /// Names consist of letter words separated by one space, apostrophe, or hyphen.
  /// This is a configurable app policy, not a universal rule for real names.
  static bool isName(
    String? value, {
    TextScript script = TextScript.any,
    bool allowHyphen = true,
    bool allowApostrophe = true,
  }) {
    if (isBlank(value) || !isUnicode(value)) return false;
    final separators = <String>[
      ' ',
      if (allowHyphen) '-',
      if (allowApostrophe) "'",
      if (allowApostrophe) '’',
    ];
    final tokens = value!.split(
      RegExp(separators.map(RegExp.escape).join('|')),
    );
    return tokens.every((part) => isAlpha(part, script: script));
  }

  /// Free-form input (including emoji) with controls and bidi overrides rejected.
  /// Tabs and line breaks are accepted only with multiline enabled.
  static bool isFreeText(String? value, {bool multiline = false}) {
    if (isBlank(value) ||
        !isUnicode(value) ||
        _dangerousBidi.hasMatch(value!)) {
      return false;
    }
    for (final rune in value.runes) {
      final ch = String.fromCharCode(rune);
      if (_control.hasMatch(ch) &&
          !(multiline && (rune == 9 || rune == 10 || rune == 13))) {
        return false;
      }
      if (!multiline && (rune == 0x2028 || rune == 0x2029)) {
        return false;
      }
    }
    return true;
  }

  static bool isLowercase(String? value) =>
      value != null &&
      value.isNotEmpty &&
      value == value.toLowerCase() &&
      _lower.hasMatch(value);
  static bool isUppercase(String? value) =>
      value != null &&
      value.isNotEmpty &&
      value == value.toUpperCase() &&
      _upper.hasMatch(value);
  static bool hasUppercase(String? value) =>
      value != null && _upper.hasMatch(value);
  static bool hasLowercase(String? value) =>
      value != null && _lower.hasMatch(value);
  static bool hasLetter(String? value) =>
      value != null && _letter.hasMatch(value);
  static bool hasDigit(String? value) =>
      value != null && _unicodeDigit.hasMatch(value);
  static bool hasSymbol(String? value) =>
      value != null && _punctOrSymbol.hasMatch(value);
  static bool isDigits(String? value, {bool unicode = false}) =>
      _full(
        value,
        unicode
            ? RegExp(r'\p{Nd}+', unicode: true)
            : RegExp(r'[0-9]+'),
      );

  /// Length in Unicode code points, not UTF-16 units or grapheme clusters.
  static int codePointLength(String value) => value.runes.length;
  static bool hasMinLength(String? value, int min) =>
      min >= 0 && isUnicode(value) && codePointLength(value!) >= min;
  static bool hasMaxLength(String? value, int max) =>
      max >= 0 && isUnicode(value) && codePointLength(value!) <= max;
  static bool hasExactLength(String? value, int length) =>
      hasMinLength(value, length) && hasMaxLength(value, length);
  static bool hasLengthBetween(String? value, int min, int max) =>
      min <= max &&
      hasMinLength(value, min) &&
      hasMaxLength(value, max);

  static bool contains(
    String? value,
    String part, {
    bool caseSensitive = true,
  }) =>
      value != null &&
      (caseSensitive
          ? value.contains(part)
          : value.toLowerCase().contains(part.toLowerCase()));
  static bool startsWith(String? value, String prefix) =>
      value?.startsWith(prefix) ?? false;
  static bool endsWith(String? value, String suffix) =>
      value?.endsWith(suffix) ?? false;
  static bool matches(
    String? value,
    RegExp pattern, {
    bool entire = true,
  }) {
    if (value == null) return false;
    if (!entire) return pattern.hasMatch(value);
    // Force the entire input, including any terminal newline. Preserves flags
    // and lets alternatives backtrack instead of accepting a partial match.
    final anchored = RegExp(
      '(?:${pattern.pattern})'
      r'(?![\s\S])',
      caseSensitive: pattern.isCaseSensitive,
      multiLine: pattern.isMultiLine,
      unicode: pattern.isUnicode,
      dotAll: pattern.isDotAll,
    );
    final match = anchored.matchAsPrefix(value);
    return match != null && match.end == value.length;
  }

  static bool equals<T>(T value, T other) => value == other;
  static bool isIn<T>(T value, Iterable<T> allowed) =>
      allowed.contains(value);
  static bool isNotIn<T>(T value, Iterable<T> blocked) =>
      !blocked.contains(value);

  /// A new candidate is unique if its key exists nowhere in the collection.
  static bool isUnique<T>(
    T value,
    Iterable<T> existing, {
    Object? Function(T)? key,
  }) {
    final candidate = key == null ? value : key(value);
    return !existing.any(
      (item) => (key == null ? item : key(item)) == candidate,
    );
  }

  static bool hasUniqueItems<T>(
    Iterable<T> items, {
    Object? Function(T)? key,
  }) {
    final seen = <Object?>{};
    return items.every(
      (item) => seen.add(key == null ? item : key(item)),
    );
  }

  static bool isUniqueText(
    String? value,
    Iterable<String> existing, {
    bool caseSensitive = false,
    bool trim = true,
  }) {
    if (isBlank(value)) return false;
    String normalize(String s) {
      final v = trim ? s.trim() : s;
      return caseSensitive ? v : v.toLowerCase();
    }

    return isUnique<String>(value!, existing, key: normalize);
  }

  /// isTaken returns true if the backend already contains the value.
  /// Network failures intentionally propagate; they do not mean "available".
  static Future<bool> isUniqueAsync<T>(
    T value,
    Future<bool> Function(T) isTaken,
  ) async => !(await isTaken(value));

  /// Arabic-Indic and Eastern Arabic-Indic digits -> ASCII.
  /// Other writing systems and decimal/group separators are left unchanged.
  static String normalizeArabicDigits(String value) {
    return String.fromCharCodes(
      value.runes.map((r) {
        if (r >= 0x0660 && r <= 0x0669) return 48 + r - 0x0660;
        if (r >= 0x06F0 && r <= 0x06F9) return 48 + r - 0x06F0;
        return r;
      }),
    );
  }

  static String? _numberInput(String? value, bool arabicDigits) =>
      value == null
      ? null
      : (arabicDigits ? normalizeArabicDigits(value) : value);
  static bool isInteger(
    String? value, {
    bool allowSign = true,
    bool arabicDigits = false,
  }) {
    final input = _numberInput(value, arabicDigits);
    return _full(
      input,
      RegExp(allowSign ? r'[+-]?[0-9]+' : r'[0-9]+'),
    );
  }

  static bool isDecimal(
    String? value, {
    bool allowSign = true,
    bool arabicDigits = false,
    bool requireFraction = false,
  }) {
    final input = _numberInput(value, arabicDigits);
    final sign = allowSign ? r'[+-]?' : '';
    final body = requireFraction
        ? r'(?:[0-9]+\.[0-9]+|\.[0-9]+)'
        : r'(?:[0-9]+(?:\.[0-9]+)?|\.[0-9]+)';
    return _full(input, RegExp(sign + body)) &&
        (double.tryParse(input!)?.isFinite ?? false);
  }

  static bool isNumber(
    String? value, {
    bool allowScientific = false,
    bool arabicDigits = false,
  }) {
    final input = _numberInput(value, arabicDigits);
    if (!allowScientific) return isDecimal(input);
    return _full(
          input,
          RegExp(
            r'[+-]?(?:[0-9]+(?:\.[0-9]+)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?',
          ),
        ) &&
        (double.tryParse(input!)?.isFinite ?? false);
  }

  static bool isNumeric(String? value, {bool arabicDigits = false}) =>
      isNumber(value, arabicDigits: arabicDigits);
  static bool isPositive(num? value) =>
      value != null && value.isFinite && value > 0;
  static bool isNegative(num? value) =>
      value != null && value.isFinite && value < 0;
  static bool isNonNegative(num? value) =>
      value != null && value.isFinite && value >= 0;
  static bool isFiniteNumber(num? value) =>
      value != null && value.isFinite;
  static bool isEven(int? value) => value?.isEven ?? false;
  static bool isOdd(int? value) => value?.isOdd ?? false;
  static bool isInRange(
    num? value,
    num min,
    num max, {
    bool inclusive = true,
  }) =>
      value != null &&
      value.isFinite &&
      min.isFinite &&
      max.isFinite &&
      min <= max &&
      (inclusive
          ? value >= min && value <= max
          : value > min && value < max);
  static bool isNumberInRange(
    String? value,
    num min,
    num max, {
    bool arabicDigits = false,
  }) {
    final input = _numberInput(value, arabicDigits);
    return isNumber(input) &&
        isInRange(num.tryParse(input!), min, max);
  }

  /// Exact integer range, including integers outside JavaScript safe-number range.
  static bool isIntegerInRange(
    String? value,
    BigInt min,
    BigInt max, {
    bool arabicDigits = false,
  }) {
    final input = _numberInput(value, arabicDigits);
    if (!isInteger(input) || min > max) return false;
    final n = BigInt.tryParse(input!);
    return n != null && n >= min && n <= max;
  }

  static bool isPercentage(num? value) => isInRange(value, 0, 100);
  static bool isLatitude(num? value) => isInRange(value, -90, 90);
  static bool isLongitude(num? value) => isInRange(value, -180, 180);
  static bool isMoney(
    String? value, {
    int fractionDigits = 2,
    bool allowNegative = false,
    bool arabicDigits = false,
  }) {
    if (fractionDigits < 0 || fractionDigits > 20) return false;
    final input = _numberInput(value, arabicDigits);
    final fractional = fractionDigits == 0
        ? ''
        : '(?:\\.[0-9]{1,$fractionDigits})?';
    return _full(
      input,
      RegExp('${allowNegative ? '-?' : ''}[0-9]+$fractional'),
    );
  }

  /// Practical ASCII email syntax, not deliverability or full RFC grammar.
  static bool isEmail(String? value) {
    if (value == null ||
        value.length > 254 ||
        value.contains(RegExp(r'\s'))) {
      return false;
    }
    final parts = value.split('@');
    if (parts.length != 2) return false;
    final local = parts.first;
    if (local.isEmpty ||
        local.length > 64 ||
        local.startsWith('.') ||
        local.endsWith('.') ||
        local.contains('..')) {
      return false;
    }
    return _full(
          local,
          RegExp(r"[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+"),
        ) &&
        isDomain(parts.last);
  }

  /// ASCII domain (including xn-- labels); does not prove DNS existence.
  static bool isDomain(String? value, {bool requireDot = true}) {
    if (value == null ||
        value.isEmpty ||
        value.length > 253 ||
        value.endsWith('.')) {
      return false;
    }
    final labels = value.split('.');
    if (requireDot && labels.length < 2) return false;
    return labels.every(
          (label) =>
              label.length <= 63 &&
              _full(
                label,
                RegExp(r'[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?'),
              ),
        ) &&
        (!requireDot || RegExp(r'[A-Za-z]').hasMatch(labels.last));
  }

  static bool isIPv4(String? value) {
    if (value == null) return false;
    final chunks = value.split('.');
    return chunks.length == 4 &&
        chunks.every(
          (chunk) =>
              _full(chunk, RegExp(r'(?:0|[1-9][0-9]{0,2})')) &&
              int.parse(chunk) <= 255,
        );
  }

  static bool isIPv6(String? value) {
    if (value == null || value.isEmpty || !value.contains(':')) {
      return false;
    }
    var input = value;
    if (input.contains('.')) {
      final pos = input.lastIndexOf(':');
      if (pos < 0 || !isIPv4(input.substring(pos + 1))) return false;
      input = '${input.substring(0, pos + 1)}0:0'; // IPv4 occupies two hextets.
    }
    final sides = input.split('::');
    if (sides.length > 2) return false;
    final parts = <String>[];
    for (final side in sides) {
      if (side.isNotEmpty) parts.addAll(side.split(':'));
    }
    if (!parts.every((p) => _full(p, RegExp(r'[0-9A-Fa-f]{1,4}')))) {
      return false;
    }
    return sides.length == 2 ? parts.length < 8 : parts.length == 8;
  }

  static bool isIP(String? value) => isIPv4(value) || isIPv6(value);

  /// Structural HTTP(S) URL validation; no network access or safety guarantee.
  static bool isUrl(
    String? value, {
    bool httpsOnly = false,
    bool allowLocalhost = false,
    bool allowCredentials = false,
  }) {
    if (value == null ||
        !isUnicode(value) ||
        _space.hasMatch(value) ||
        _control.hasMatch(value) ||
        value.contains('\\')) {
      return false;
    }
    try {
      final uri = Uri.parse(value);
      if (!uri.hasAuthority ||
          uri.host.isEmpty ||
          (uri.scheme != 'https' &&
              (httpsOnly || uri.scheme != 'http'))) {
        return false;
      }
      if (!allowCredentials && uri.authority.contains('@')) {
        return false;
      }
      if (uri.hasPort && (uri.port < 1 || uri.port > 65535)) {
        return false;
      }
      final host = uri.host;
      return isDomain(host) ||
          isIP(host) ||
          (allowLocalhost && host.toLowerCase() == 'localhost');
    } on FormatException {
      return false;
    } on ArgumentError {
      return false;
    }
  }

  /// E.164-shaped international number; not country assignment or existence.
  static bool isPhoneE164(String? value) =>
      _full(value, RegExp(r'\+[1-9][0-9]{1,14}'));
  static bool isPhone(
    String? value, {
    int minDigits = 7,
    int maxDigits = 15,
    bool allowFormatting = true,
    bool arabicDigits = false,
  }) {
    if (minDigits < 1 || maxDigits < minDigits || value == null) {
      return false;
    }
    var v = _numberInput(value, arabicDigits)!;
    if (allowFormatting) {
      if (!_full(v, RegExp(r'\+?[0-9() .-]+')) ||
          !isDigits(v.replaceAll(RegExp(r'[+() .-]'), ''))) {
        return false;
      }
      v = v.replaceAll(RegExp(r'[() .-]'), '');
    }
    if (!_full(v, RegExp(r'\+?[0-9]+'))) return false;
    final count = v.startsWith('+') ? v.length - 1 : v.length;
    return count >= minDigits && count <= maxDigits;
  }

  static bool isUsername(
    String? value, {
    int min = 3,
    int max = 30,
  }) =>
      hasLengthBetween(value, min, max) &&
      _full(value, RegExp(r'[A-Za-z0-9][A-Za-z0-9_.-]*'));
  static bool isSlug(String? value) =>
      _full(value, RegExp(r'[a-z0-9]+(?:-[a-z0-9]+)*'));
  static bool isUuid(String? value, {int? version}) {
    if (!_full(
      value,
      RegExp(
        r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}',
      ),
    )) {
      return false;
    }
    if (version == null) return true; // General UUID shape only.
    final uuid = value!;
    return version >= 1 &&
        version <= 8 &&
        uuid[14] == '$version' &&
        '89abAB'.contains(uuid[19]);
  }

  static bool isHex(String? value, {bool allowPrefix = false}) =>
      _full(
        value,
        RegExp(
          allowPrefix ? r'(?:0[xX])?[A-Fa-f0-9]+' : r'[A-Fa-f0-9]+',
        ),
      );
  static bool isHexColor(
    String? value, {
    bool allowAlpha = true,
    bool allowShort = true,
  }) {
    if (value == null || !value.startsWith('#')) return false;
    final digits = value.substring(1);
    final lengths = <int>{
      6,
      if (allowShort) 3,
      if (allowAlpha) 8,
      if (allowAlpha && allowShort) 4,
    };
    return lengths.contains(digits.length) && isHex(digits);
  }

  /// Gregorian calendar date, exactly YYYY-MM-DD (years 0001–9999).
  static bool isDate(String? value) {
    if (!_full(value, RegExp(r'[0-9]{4}-[0-9]{2}-[0-9]{2}'))) {
      return false;
    }
    final parts = value!.split('-').map(int.parse).toList();
    final year = parts[0], month = parts[1], day = parts[2];
    if (year < 1 || month < 1 || month > 12 || day < 1) return false;
    final date = DateTime.utc(year, month, day);
    return date.year == year &&
        date.month == month &&
        date.day == day;
  }

  static bool isTime(String? value, {bool allowSeconds = true}) =>
      _full(
        value,
        RegExp(
          allowSeconds
              ? r'(?:[01][0-9]|2[0-3]):[0-5][0-9](?::[0-5][0-9])?'
              : r'(?:[01][0-9]|2[0-3]):[0-5][0-9]',
        ),
      );

  /// Strict ISO 8601 subset: date T time, optional fractions and zone.
  static bool isIsoDateTime(
    String? value, {
    bool requireTimezone = false,
  }) {
    if (value == null) return false;
    final m = RegExp(
      r'^([0-9]{4}-[0-9]{2}-[0-9]{2})T([0-9]{2}:[0-9]{2}:[0-9]{2})(?:\.[0-9]{1,6})?(Z|[+-][0-9]{2}:[0-9]{2})?$',
    ).firstMatch(value);
    if (m == null ||
        m.end != value.length ||
        !isDate(m[1]) ||
        !isTime(m[2])) {
      return false;
    }
    final zone = m[3];
    if (zone == null) return !requireTimezone;
    if (zone == 'Z') return true;
    return isTime(zone.substring(1), allowSeconds: false);
  }

  static bool isDateBetween(String? value, String min, String max) =>
      value != null &&
      isDate(value) &&
      isDate(min) &&
      isDate(max) &&
      min.compareTo(max) <= 0 &&
      value.compareTo(min) >= 0 &&
      value.compareTo(max) <= 0;

  static bool isJson(String? value) {
    if (value == null) return false;
    try {
      jsonDecode(value);
      return true;
    } on FormatException {
      return false;
    }
  }

  static bool isJsonObject(String? value) {
    if (value == null) return false;
    try {
      return jsonDecode(value) is Map;
    } on FormatException {
      return false;
    }
  }

  static bool isJsonArray(String? value) {
    if (value == null) return false;
    try {
      return jsonDecode(value) is List;
    } on FormatException {
      return false;
    }
  }

  static bool isBase64(
    String? value, {
    bool urlSafe = false,
    bool allowUnpadded = false,
  }) {
    if (value == null || value.isEmpty) return false;
    final pattern = urlSafe
        ? RegExp(r'[A-Za-z0-9_-]+={0,2}')
        : RegExp(r'[A-Za-z0-9+/]+={0,2}');
    if (!_full(value, pattern)) return false;
    try {
      final bytes = base64.decode(base64.normalize(value));
      final canonical = urlSafe
          ? base64Url.encode(bytes)
          : base64.encode(bytes);
      return value == canonical ||
          (allowUnpadded && value == canonical.replaceAll('=', ''));
    } on FormatException {
      return false;
    }
  }

  static bool isFileExtension(
    String? name,
    Iterable<String> allowed,
  ) {
    if (isBlank(name)) return false;
    final filename = name!.replaceAll('\\', '/').split('/').last;
    final dot = filename.lastIndexOf('.');
    if (dot <= 0 || dot == filename.length - 1) return false;
    final extension = filename.substring(dot + 1).toLowerCase();
    return allowed.any(
      (ext) =>
          ext.toLowerCase().replaceFirst(RegExp(r'^\.'), '') ==
          extension,
    );
  }

  static bool isFileSize(
    int? bytes, {
    required int maxBytes,
    int minBytes = 0,
  }) =>
      bytes != null &&
      minBytes >= 0 &&
      maxBytes >= minBytes &&
      bytes >= minBytes &&
      bytes <= maxBytes;
  static bool isMimeType(String? value, Iterable<String> allowed) =>
      value != null &&
      allowed.any(
        (type) => type.toLowerCase() == value.toLowerCase(),
      );

  /// Luhn checksum only; does not prove a card is valid or belongs to anyone.
  static bool passesLuhn(String? value) {
    if (!isDigits(value)) return false;
    var sum = 0;
    var doubleNext = false;
    for (final digit in value!.codeUnits.reversed) {
      var n = digit - 48;
      if (doubleNext) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      doubleNext = !doubleNext;
    }
    return sum % 10 == 0;
  }

  static bool isCardNumber(String? value) {
    if (value == null || !_full(value, RegExp(r'[0-9 -]+'))) {
      return false;
    }
    final digits = value.replaceAll(RegExp(r'[ -]'), '');
    return digits.length >= 12 &&
        digits.length <= 19 &&
        !RegExp(r'^0+$').hasMatch(digits) &&
        passesLuhn(digits);
  }

  /// ISBN-10 or ISBN-13 checksum, no publication lookup.
  static bool isIsbn(String? value) {
    if (value == null) return false;
    final s = value.replaceAll(RegExp(r'[ -]'), '').toUpperCase();
    if (_full(s, RegExp(r'[0-9]{9}[0-9X]'))) {
      var sum = 0;
      for (var i = 0; i < 10; i++) {
        final d = s[i] == 'X' ? 10 : int.parse(s[i]);
        sum += d * (10 - i);
      }
      return sum % 11 == 0;
    }
    if (!_full(s, RegExp(r'97[89][0-9]{10}'))) return false;
    var sum = 0;
    for (var i = 0; i < 13; i++) {
      sum += int.parse(s[i]) * (i.isEven ? 1 : 3);
    }
    return sum % 10 == 0;
  }

  /// Generic IBAN format + MOD-97; pass country lengths for stricter checks.
  static bool isIban(
    String? value, {
    Map<String, int>? countryLengths,
  }) {
    if (value == null) return false;
    final s = value.replaceAll(' ', '').toUpperCase();
    if (!_full(s, RegExp(r'[A-Z]{2}[0-9]{2}[A-Z0-9]{11,30}'))) {
      return false;
    }
    if (countryLengths != null &&
        countryLengths[s.substring(0, 2)] != s.length) {
      return false;
    }
    final reordered = s.substring(4) + s.substring(0, 4);
    var remainder = 0;
    for (final c in reordered.codeUnits) {
      remainder = c >= 65
          ? (remainder * 100 + c - 55) % 97
          : (remainder * 10 + c - 48) % 97;
    }
    return remainder == 1;
  }

  static bool isBooleanText(
    String? value, {
    bool allowNumeric = false,
  }) =>
      value != null &&
      (const ['true', 'false'].contains(value.toLowerCase()) ||
          (allowNumeric && const ['0', '1'].contains(value)));
  static bool isTrue(bool? value) => value == true;
  static bool isFalse(bool? value) => value == false;
  static bool isCollectionSize(
    Iterable<Object?>? value, {
    int min = 0,
    required int max,
  }) =>
      value != null &&
      min >= 0 &&
      min <= max &&
      value.length >= min &&
      value.length <= max;

  static bool isPassword(
    String? value, {
    PasswordPolicy policy = const PasswordPolicy(),
  }) => policy.accepts(value);
  static PasswordReport passwordStrength(
    String? value, {
    PasswordPolicy policy = const PasswordPolicy(),
  }) => PasswordReport.evaluate(value, policy: policy);
  static bool isStrongPassword(
    String? value, {
    PasswordPolicy policy = const PasswordPolicy(),
  }) {
    final report = passwordStrength(value, policy: policy);
    return report.meetsPolicy && report.score >= 70;
  }
}

/// Configurable password *policy*, separate from the heuristic strength meter.
/// Password values are never trimmed, normalized, logged, or stored in a report.
class PasswordPolicy {
  final int minLength;
  final int? maxLength;
  final bool requireUppercase,
      requireLowercase,
      requireDigit,
      requireSymbol,
      allowWhitespace;
  final Set<String> blockedPasswords;
  final List<String> forbiddenSubstrings;

  const PasswordPolicy({
    this.minLength = 15,
    this.maxLength,
    this.requireUppercase = false,
    this.requireLowercase = false,
    this.requireDigit = false,
    this.requireSymbol = false,
    this.allowWhitespace = true,
    this.blockedPasswords = const {},
    this.forbiddenSubstrings = const [],
  });

  static const _obvious = {
    'password',
    'password123',
    'password1234',
    '123456',
    '12345678',
    '123456789',
    '1234567890',
    'qwerty',
    'qwerty123',
    'letmein',
    'admin',
    'iloveyou',
    '111111',
    '000000',
    '123456789012345',
  };

  /// Stable error identifiers, suitable for localization.
  List<String> violations(String? password) {
    if (password == null || password.isEmpty) return ['required'];
    final errors = <String>[];
    if (!Validator.isUnicode(password)) return ['malformedUnicode'];
    if (minLength < 1 ||
        (maxLength != null && maxLength! < minLength)) {
      throw ArgumentError('Invalid password length policy.');
    }
    final length = Validator.codePointLength(password);
    if (length < minLength) errors.add('minLength');
    if (maxLength != null && length > maxLength!) {
      errors.add('maxLength');
    }
    if (Validator._control.hasMatch(password) ||
        Validator._dangerousBidi.hasMatch(password)) {
      errors.add('controlCharacter');
    }
    if (requireUppercase && !Validator.hasUppercase(password)) {
      errors.add('uppercase');
    }
    if (requireLowercase && !Validator.hasLowercase(password)) {
      errors.add('lowercase');
    }
    if (requireDigit && !Validator.hasDigit(password)) {
      errors.add('digit');
    }
    if (requireSymbol && !Validator.hasSymbol(password)) {
      errors.add('symbol');
    }
    if (!allowWhitespace && Validator.containsWhitespace(password)) {
      errors.add('whitespace');
    }
    final folded = password.toLowerCase();
    if (_obvious.contains(folded) ||
        blockedPasswords.any((p) => p.toLowerCase() == folded)) {
      errors.add('blocked');
    }
    if (forbiddenSubstrings.any(
      (part) =>
          part.isNotEmpty && folded.contains(part.toLowerCase()),
    )) {
      errors.add('forbiddenSubstring');
    }
    if (password.trim().isEmpty) errors.add('blank');
    return List.unmodifiable(errors);
  }

  bool accepts(String? password) => violations(password).isEmpty;
}

class PasswordReport {
  final int score;
  final PasswordStrength strength;
  final int length;
  final bool hasUppercase,
      hasLowercase,
      hasDigit,
      hasSymbol,
      hasWhitespace;
  final List<String> violations;
  final List<String> suggestions;
  bool get meetsPolicy => violations.isEmpty;

  const PasswordReport._({
    required this.score,
    required this.strength,
    required this.length,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.hasSymbol,
    required this.hasWhitespace,
    required this.violations,
    required this.suggestions,
  });

  /// Transparent UI heuristic, NOT measured entropy, breach checking, or a
  /// reliable prediction of cracking time. Never use it as sole security proof.
  factory PasswordReport.evaluate(
    String? password, {
    PasswordPolicy policy = const PasswordPolicy(),
  }) {
    final errors = policy.violations(password);
    final value = Validator.isUnicode(password) ? password! : '';
    final length = Validator.codePointLength(value);
    final upper = Validator.hasUppercase(value),
        lower = Validator.hasLowercase(value);
    final digit = Validator.hasDigit(value),
        symbol = Validator.hasSymbol(value);
    final uncasedLetter =
        Validator.hasLetter(value) && !upper && !lower;
    final whitespace = Validator.containsWhitespace(value);
    final suggestions = <String>[];
    int score = (length * 4).clamp(0, 76).toInt();
    final classes = [
      upper,
      lower,
      digit,
      symbol,
      uncasedLetter,
    ].where((v) => v).length;
    score += ((classes - 1).clamp(0, 3) * 8).toInt();
    if (length < policy.minLength) {
      suggestions.add('useMoreCharacters');
    }
    if (length > 0 && value.runes.toSet().length <= 2) {
      score = score.clamp(0, 15).toInt();
      suggestions.add('avoidRepeatedCharacters');
    } else if (length >= 4 &&
        RegExp(r'(.)\1{3,}', unicode: true).hasMatch(value)) {
      score -= 12;
      suggestions.add('avoidRepeatedCharacters');
    }
    final lowered = value.toLowerCase();
    final obviousSequence = [
      '1234',
      '4321',
      'abcd',
      'qwerty',
      'password',
    ].any(lowered.contains);
    if (obviousSequence) {
      score -= 15;
      suggestions.add('avoidPredictableSequences');
    }
    if (length >= 6 &&
        RegExp(r'^(.{1,8})\1{2,}$', unicode: true).hasMatch(value)) {
      score = score.clamp(0, 30).toInt();
      if (!suggestions.contains('avoidRepeatedCharacters')) {
        suggestions.add('avoidRepeatedCharacters');
      }
    }
    if (errors.contains('blocked') ||
        errors.contains('forbiddenSubstring') ||
        errors.contains('blank') ||
        errors.contains('malformedUnicode') ||
        errors.contains('controlCharacter')) {
      score = score.clamp(0, 15).toInt();
    }
    if (length < 8) score = score.clamp(0, 30).toInt();
    score = score.clamp(0, 100).toInt();
    final strength = score < 20
        ? PasswordStrength.veryWeak
        : score < 40
        ? PasswordStrength.weak
        : score < 70
        ? PasswordStrength.fair
        : score < 90
        ? PasswordStrength.strong
        : PasswordStrength.veryStrong;
    if (classes < 2 && length < 19) {
      suggestions.add('considerLongerPassphrase');
    }
    return PasswordReport._(
      score: score,
      strength: strength,
      length: length,
      hasUppercase: upper,
      hasLowercase: lower,
      hasDigit: digit,
      hasSymbol: symbol,
      hasWhitespace: whitespace,
      violations: List.unmodifiable(errors),
      suggestions: List.unmodifiable(suggestions),
    );
  }
}

/// Generic combinators: compatible with Flutter's FormFieldValidator<T>.
abstract final class Validation {
  static FieldRule<T> custom<T>(Check<T?> check, String message) =>
      (value) => check(value) ? null : message;

  /// First failing rule wins. An empty rules list accepts everything.
  static FieldRule<T> all<T>(Iterable<FieldRule<T>> rules) {
    final snapshot = List<FieldRule<T>>.unmodifiable(rules);
    return (value) {
      for (final rule in snapshot) {
        final error = rule(value);
        if (error != null) return error;
      }
      return null;
    };
  }

  /// At least one rule must pass; an empty list fails.
  static FieldRule<T> any<T>(
    Iterable<FieldRule<T>> rules, {
    required String message,
  }) {
    final snapshot = List<FieldRule<T>>.unmodifiable(rules);
    return (value) =>
        snapshot.any((rule) => rule(value) == null) ? null : message;
  }

  /// Skip rules only when the value is empty according to the supplied predicate.
  static FieldRule<T> optional<T>(
    FieldRule<T> rule, {
    bool Function(T?)? whenEmpty,
  }) =>
      (value) => (whenEmpty?.call(value) ?? Validator.isEmpty(value))
      ? null
      : rule(value);
  static FieldRule<T> when<T>(
    bool Function(T?) condition,
    FieldRule<T> rule,
  ) =>
      (value) => condition(value) ? rule(value) : null;
  static FieldRule<T> not<T>(FieldRule<T> rule, String message) =>
      (value) => rule(value) == null ? message : null;
  static List<String> errors<T>(
    T? value,
    Iterable<FieldRule<T>> rules,
  ) => List.unmodifiable(
    rules.map((rule) => rule(value)).whereType<String>(),
  );
}

/// Localized field rule factories. Supply language per field or customize text.
/// Any predicate not wrapped here is available via [custom].
class Rules {
  final ValidationLanguage language;
  const Rules({this.language = ValidationLanguage.en});
  String _message(String en, String ar, String? override) =>
      override ?? (language == ValidationLanguage.ar ? ar : en);
  FieldRule<T> custom<T>(
    Check<T?> check, {
    required String message,
  }) => Validation.custom<T>(check, message);
  FieldRule<T> required<T>({String? message, bool trim = true}) =>
      custom<T>(
        (v) => Validator.isNotEmpty(v, trim: trim),
        message: _message(
          'This field is required.',
          'هذا الحقل مطلوب.',
          message,
        ),
      );
  FieldRule<String> alpha({
    TextScript script = TextScript.any,
    String? message,
  }) => _string(
    (v) => Validator.isAlpha(v, script: script),
    'Enter letters only.',
    'أدخل حروفًا فقط.',
    message,
  );
  FieldRule<String> alphanumeric({
    TextScript script = TextScript.any,
    String? message,
  }) => _string(
    (v) => Validator.isAlphanumeric(v, script: script),
    'Enter letters and digits only.',
    'أدخل حروفًا وأرقامًا فقط.',
    message,
  );
  FieldRule<String> text({
    TextScript script = TextScript.any,
    bool allowDigits = false,
    String allowedPunctuation = '',
    String? message,
  }) => _string(
    (v) => Validator.isText(
      v,
      script: script,
      allowDigits: allowDigits,
      allowedPunctuation: allowedPunctuation,
    ),
    'Enter valid text.',
    'أدخل نصًا صالحًا.',
    message,
  );
  FieldRule<String> name({
    TextScript script = TextScript.any,
    String? message,
  }) => _string(
    (v) => Validator.isName(v, script: script),
    'Enter a valid name.',
    'أدخل اسمًا صالحًا.',
    message,
  );
  FieldRule<String> freeText({
    bool multiline = true,
    String? message,
  }) => _string(
    (v) => Validator.isFreeText(v, multiline: multiline),
    'Enter valid text.',
    'أدخل نصًا صالحًا.',
    message,
  );
  FieldRule<String> email({String? message}) => _string(
    Validator.isEmail,
    'Enter a valid email address.',
    'أدخل بريدًا إلكترونيًا صالحًا.',
    message,
  );
  FieldRule<String> url({bool httpsOnly = false, String? message}) =>
      _string(
        (v) => Validator.isUrl(v, httpsOnly: httpsOnly),
        'Enter a valid URL.',
        'أدخل رابطًا صالحًا.',
        message,
      );
  FieldRule<String> phone({
    bool international = false,
    String? message,
  }) => _string(
    (v) => international
        ? Validator.isPhoneE164(v)
        : Validator.isPhone(v, arabicDigits: true),
    'Enter a valid phone number.',
    'أدخل رقم هاتف صالحًا.',
    message,
  );
  FieldRule<String> integer({
    bool allowSign = true,
    bool arabicDigits = true,
    String? message,
  }) => _string(
    (v) => Validator.isInteger(
      v,
      allowSign: allowSign,
      arabicDigits: arabicDigits,
    ),
    'Enter an integer.',
    'أدخل عددًا صحيحًا.',
    message,
  );
  FieldRule<String> number({
    bool arabicDigits = true,
    String? message,
  }) => _string(
    (v) => Validator.isNumber(v, arabicDigits: arabicDigits),
    'Enter a valid number.',
    'أدخل رقمًا صالحًا.',
    message,
  );
  FieldRule<String> range(
    num min,
    num max, {
    bool arabicDigits = true,
    String? message,
  }) => _string(
    (v) => Validator.isNumberInRange(
      v,
      min,
      max,
      arabicDigits: arabicDigits,
    ),
    'Enter a number between $min and $max.',
    'أدخل رقمًا بين $min و$max.',
    message,
  );
  FieldRule<String> digits({bool unicode = false, String? message}) =>
      _string(
        (v) => Validator.isDigits(v, unicode: unicode),
        'Enter digits only.',
        'أدخل أرقامًا فقط.',
        message,
      );
  FieldRule<String> minLength(int min, {String? message}) => _string(
    (v) => Validator.hasMinLength(v, min),
    'Enter at least $min characters.',
    'أدخل $min أحرف على الأقل.',
    message,
  );
  FieldRule<String> maxLength(int max, {String? message}) => _string(
    (v) => Validator.hasMaxLength(v, max),
    'Enter at most $max characters.',
    'أدخل $max أحرف على الأكثر.',
    message,
  );
  FieldRule<String> exactLength(int length, {String? message}) =>
      _string(
        (v) => Validator.hasExactLength(v, length),
        'Enter exactly $length characters.',
        'أدخل $length أحرف بالضبط.',
        message,
      );
  FieldRule<String> username({
    String? message,
    int min = 3,
    int max = 30,
  }) => _string(
    (v) => Validator.isUsername(v, min: min, max: max),
    'Enter a valid username.',
    'أدخل اسم مستخدم صالحًا.',
    message,
  );
  FieldRule<String> date({String? message}) => _string(
    Validator.isDate,
    'Enter a valid date (YYYY-MM-DD).',
    'أدخل تاريخًا صالحًا.',
    message,
  );
  FieldRule<String> time({String? message}) => _string(
    Validator.isTime,
    'Enter a valid time.',
    'أدخل وقتًا صالحًا.',
    message,
  );
  FieldRule<String> pattern(
    RegExp expression, {
    required String message,
  }) => _string(
    (v) => Validator.matches(v, expression),
    message,
    message,
    message,
  );
  FieldRule<String> unique(
    Iterable<String> existing, {
    bool caseSensitive = false,
    String? message,
  }) => _string(
    (v) => Validator.isUniqueText(
      v,
      existing,
      caseSensitive: caseSensitive,
    ),
    'This value is already in use.',
    'هذه القيمة مستخدمة مسبقًا.',
    message,
  );

  /// Getter called at validation time, so confirmation uses the latest value.
  FieldRule<T> equals<T>(T? Function() other, {String? message}) =>
      custom<T>(
        (v) => v != null && v == other(),
        message: _message(
          'The values do not match.',
          'القيمتان غير متطابقتين.',
          message,
        ),
      );
  FieldRule<String> password({
    PasswordPolicy policy = const PasswordPolicy(),
    bool strong = false,
    String? message,
  }) => (value) {
    final violations = policy.violations(value);
    if (violations.isEmpty) {
      if (!strong ||
          Validator.isStrongPassword(value, policy: policy)) {
        return null;
      }
      return _message(
        'Choose a less predictable password.',
        'اختر كلمة مرور أصعب في التخمين.',
        message,
      );
    }
    final code = violations.first;
    if (message != null) return message;
    final en = switch (code) {
      'required' || 'blank' => 'Enter a password.',
      'minLength' => 'Use at least ${policy.minLength} characters.',
      'maxLength' => 'Use at most ${policy.maxLength} characters.',
      'uppercase' => 'Include an uppercase letter.',
      'lowercase' => 'Include a lowercase letter.',
      'digit' => 'Include a digit.',
      'symbol' => 'Include a symbol.',
      'whitespace' => 'Do not use whitespace.',
      'blocked' ||
      'forbiddenSubstring' => 'Choose a different password.',
      _ => 'Enter a valid password.',
    };
    final ar = switch (code) {
      'required' || 'blank' => 'أدخل كلمة مرور.',
      'minLength' => 'استخدم ${policy.minLength} حرفًا على الأقل.',
      'maxLength' => 'استخدم ${policy.maxLength} حرفًا على الأكثر.',
      'uppercase' => 'أضف حرفًا كبيرًا.',
      'lowercase' => 'أضف حرفًا صغيرًا.',
      'digit' => 'أضف رقمًا.',
      'symbol' => 'أضف رمزًا.',
      'whitespace' => 'لا تستخدم المسافات.',
      'blocked' || 'forbiddenSubstring' => 'اختر كلمة مرور مختلفة.',
      _ => 'أدخل كلمة مرور صالحة.',
    };
    return _message(en, ar, null);
  };

  FieldRule<String> _string(
    Check<String?> check,
    String en,
    String ar,
    String? message,
  ) => custom<String>(check, message: _message(en, ar, message));
}
