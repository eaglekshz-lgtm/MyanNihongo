// ignore_for_file: unnecessary_brace_in_string_interps

class JapaneseHighlightRange {
  final int start;
  final int end;

  const JapaneseHighlightRange({required this.start, required this.end})
    : assert(start >= 0),
      assert(end >= start);
}

enum _JapaneseWordClass { verb, iAdjective, naAdjective, nominal, inflexible }

class JapaneseHighlightMatcher {
  static List<JapaneseHighlightRange> findRanges({
    required String sentence,
    required String target,
    String reading = '',
    String partOfSpeech = '',
    String? dictionaryForm,
  }) {
    final lookup = (dictionaryForm?.trim().isNotEmpty ?? false)
        ? dictionaryForm!.trim()
        : target.trim();
    if (sentence.isEmpty || lookup.isEmpty) return const [];

    final exactRanges = _findExactLookupRanges(
      sentence: sentence,
      lookupForms: _lookupForms(lookup),
      partOfSpeech: partOfSpeech,
    );
    if (exactRanges.isNotEmpty) return exactRanges;

    final ranges = <JapaneseHighlightRange>[];
    for (final lookupForm in _lookupForms(lookup)) {
      final wordClass = _classify(
        word: lookupForm,
        reading: reading,
        partOfSpeech: partOfSpeech,
      );
      final candidates = _surfaceCandidates(
        word: lookupForm,
        reading: reading.trim(),
        wordClass: wordClass,
        partOfSpeech: partOfSpeech,
      );

      for (final candidate in candidates) {
        var cursor = 0;
        while (cursor < sentence.length) {
          final index = sentence.indexOf(candidate.surface, cursor);
          if (index < 0) break;

          final end = index + candidate.surface.length;
          if (!_overlapsExisting(ranges, index, end) &&
              _hasSafeBoundaries(sentence, index, end, candidate)) {
            ranges.add(JapaneseHighlightRange(start: index, end: end));
          }
          cursor = end;
        }
      }
    }

    ranges.sort((a, b) => a.start.compareTo(b.start));
    return ranges;
  }

  static List<JapaneseHighlightRange> _findExactLookupRanges({
    required String sentence,
    required List<String> lookupForms,
    required String partOfSpeech,
  }) {
    for (final lookupForm in lookupForms) {
      final ranges = <JapaneseHighlightRange>[];
      var cursor = 0;

      while (cursor < sentence.length) {
        final index = sentence.indexOf(lookupForm, cursor);
        if (index < 0) break;

        final end = index + lookupForm.length;
        if (_hasSafeExactBoundaries(
          sentence,
          index,
          end,
          lookupForm,
          partOfSpeech,
        )) {
          if (!_shouldPreferFallbackAfterExact(
            sentence,
            end,
            lookupForm,
            partOfSpeech,
          )) {
            ranges.add(JapaneseHighlightRange(start: index, end: end));
          }
        }
        cursor = end;
      }

      if (ranges.isNotEmpty) return ranges;
    }
    return const [];
  }

  static bool _hasSafeExactBoundaries(
    String sentence,
    int start,
    int end,
    String lookupForm,
    String partOfSpeech,
  ) {
    if (lookupForm.length > 1) return true;
    final wordClass = _classify(
      word: lookupForm,
      reading: '',
      partOfSpeech: partOfSpeech,
    );
    return _hasSafeBoundaries(
      sentence,
      start,
      end,
      _SurfaceCandidate(
        lookupForm,
        wordClass == _JapaneseWordClass.nominal
            ? _CandidateBoundary.nominal
            : _CandidateBoundary.inflecting,
      ),
    );
  }

  static bool _shouldPreferFallbackAfterExact(
    String sentence,
    int end,
    String lookupForm,
    String partOfSpeech,
  ) {
    if (end >= sentence.length) return false;

    if (_startsWithAny(sentence, end, _suruContinuations)) {
      return true;
    }

    if (_hasNaAdjectiveRole(partOfSpeech, lookupForm, '')) {
      return _startsWithAny(sentence, end, _naAdjectiveContinuations);
    }

    return false;
  }

  static List<String> _lookupForms(String word) {
    final forms = <String>[];

    void add(String value) {
      final trimmed = value.trim();
      if (trimmed.isEmpty || forms.contains(trimmed)) return;
      forms.add(trimmed);
    }

    void addCanonical(String value) {
      final cleaned = value.trim().replaceAll(RegExp(r'[\s　]+'), '');
      if (cleaned.isEmpty) return;

      if (cleaned.endsWith('します')) {
        final stem = cleaned.substring(0, cleaned.length - 'します'.length);
        add('${stem}する');
        add(stem);
        return;
      }

      if (cleaned.endsWith('する')) {
        add(cleaned);
        add(cleaned.substring(0, cleaned.length - 'する'.length));
        return;
      }

      if (cleaned.endsWith('です')) {
        add(cleaned.substring(0, cleaned.length - 'です'.length));
        return;
      }

      if (cleaned.endsWith('だ')) {
        add(cleaned.substring(0, cleaned.length - 'だ'.length));
        return;
      }

      if (cleaned.endsWith('な')) {
        add(cleaned);
        add(cleaned.substring(0, cleaned.length - 'な'.length));
        return;
      }

      add(cleaned);
    }

    final compact = word.trim().replaceAll(RegExp(r'[\s　]+'), '');
    final parentheticalSuru = compact.replaceAll(RegExp(r'[（(]する[）)]'), 'する');
    final withoutParenthetical = compact.replaceAll(
      RegExp(r'[（(][^）)]*[）)]'),
      '',
    );

    addCanonical(parentheticalSuru.replaceAll('・する', 'する'));
    addCanonical(parentheticalSuru.replaceAll('・する', ''));
    addCanonical(withoutParenthetical);

    return forms;
  }

  static List<_SurfaceCandidate> _surfaceCandidates({
    required String word,
    required String reading,
    required _JapaneseWordClass wordClass,
    required String partOfSpeech,
  }) {
    final surfaces = <String, _SurfaceCandidate>{};

    void addAll(Iterable<String> values, _CandidateBoundary boundary) {
      for (final value in values) {
        final surface = value.trim();
        if (surface.isEmpty) continue;
        final existing = surfaces[surface];
        if (existing == null ||
            existing.boundary == _CandidateBoundary.nominal) {
          surfaces[surface] = _SurfaceCandidate(surface, boundary);
        }
      }
    }

    final boundary = wordClass == _JapaneseWordClass.nominal
        ? _CandidateBoundary.nominal
        : _CandidateBoundary.inflecting;

    switch (wordClass) {
      case _JapaneseWordClass.verb:
        final verbBoundary = word == 'する'
            ? _CandidateBoundary.suruInflecting
            : _CandidateBoundary.inflecting;
        addAll(_verbSurfaces(word, reading), verbBoundary);
        if (_shouldGenerateReadingForms(word, reading)) {
          addAll(_verbSurfaces(reading, ''), _CandidateBoundary.inflecting);
        }
        break;
      case _JapaneseWordClass.iAdjective:
        addAll(_iAdjectiveSurfaces(word), _CandidateBoundary.inflecting);
        if (_shouldGenerateReadingForms(word, reading)) {
          addAll(_iAdjectiveSurfaces(reading), _CandidateBoundary.inflecting);
        }
        break;
      case _JapaneseWordClass.naAdjective:
        addAll(_naAdjectiveSurfaces(word), _CandidateBoundary.inflecting);
        final canUseSuruStem = _canBehaveAsSuruStem(word);
        if (canUseSuruStem) {
          addAll(
            _suruSurfaces(_naAdjectiveBase(word)),
            _CandidateBoundary.inflecting,
          );
        }
        if (_shouldGenerateReadingForms(word, reading)) {
          addAll(_naAdjectiveSurfaces(reading), _CandidateBoundary.inflecting);
          if (_canUseReadingAsSuruStem(word, reading)) {
            addAll(
              _suruSurfaces(_naAdjectiveBase(reading)),
              _CandidateBoundary.inflecting,
            );
          }
        }
        break;
      case _JapaneseWordClass.nominal:
      case _JapaneseWordClass.inflexible:
        addAll([word], boundary);
        final canUseSuruStem = _canBehaveAsSuruStem(word);
        if (wordClass == _JapaneseWordClass.nominal && canUseSuruStem) {
          addAll(_suruSurfaces(word), _CandidateBoundary.inflecting);
        }
        if (_shouldGenerateReadingForms(word, reading)) {
          addAll([reading], boundary);
          if (wordClass == _JapaneseWordClass.nominal &&
              _canUseReadingAsSuruStem(word, reading)) {
            addAll(_suruSurfaces(reading), _CandidateBoundary.inflecting);
          }
        }
        if (_looksLikeExpression(partOfSpeech)) {
          addAll(_expressionSurfaces(word), _CandidateBoundary.nominal);
        }
        break;
    }

    if (_hasNominalRole(partOfSpeech)) {
      addAll([word], _CandidateBoundary.nominal);
      if (_canBehaveAsSuruStem(word)) {
        addAll(_suruSurfaces(word), _CandidateBoundary.inflecting);
      }
      if (_shouldGenerateReadingForms(word, reading)) {
        addAll([reading], _CandidateBoundary.nominal);
        if (_canUseReadingAsSuruStem(word, reading)) {
          addAll(_suruSurfaces(reading), _CandidateBoundary.inflecting);
        }
      }
    }

    if (_hasNaAdjectiveRole(partOfSpeech, word, reading)) {
      addAll(_naAdjectiveSurfaces(word), _CandidateBoundary.inflecting);
      if (_shouldGenerateReadingForms(word, reading)) {
        addAll(_naAdjectiveSurfaces(reading), _CandidateBoundary.inflecting);
      }
    }

    if (_hasSuruVerbRole(partOfSpeech) && _canBehaveAsSuruStem(word)) {
      addAll(_suruSurfaces(word), _CandidateBoundary.inflecting);
      if (_shouldGenerateReadingForms(word, reading) &&
          _canUseReadingAsSuruStem(word, reading)) {
        addAll(_suruSurfaces(reading), _CandidateBoundary.inflecting);
      }
    }

    final candidates = surfaces.values.toList()
      ..sort((a, b) {
        final lengthCompare = b.surface.length.compareTo(a.surface.length);
        if (lengthCompare != 0) return lengthCompare;
        return a.surface.compareTo(b.surface);
      });
    return candidates;
  }

  static _JapaneseWordClass _classify({
    required String word,
    required String reading,
    required String partOfSpeech,
  }) {
    final pos = partOfSpeech.toLowerCase();
    if (_containsAny(pos, const ['adverb', '副詞', 'particle', '助詞'])) {
      return _JapaneseWordClass.inflexible;
    }
    if (_containsAny(pos, const ['verb', '動詞', '五段', '一段'])) {
      return _JapaneseWordClass.verb;
    }
    if (_containsAny(pos, const ['na-adjective', 'na adjective', '形容動詞'])) {
      return _JapaneseWordClass.naAdjective;
    }
    if (_containsAny(pos, const ['i-adjective', 'i adjective', 'い形容詞'])) {
      return _JapaneseWordClass.iAdjective;
    }
    if (_containsAny(pos, const ['adjective', '形容詞'])) {
      if (_isLikelyIAdjective(word, reading)) {
        return _JapaneseWordClass.iAdjective;
      }
      return _JapaneseWordClass.naAdjective;
    }
    if (_containsAny(pos, const ['noun', '名詞', '代名詞'])) {
      return _JapaneseWordClass.nominal;
    }
    if (_looksLikeVerb(word, reading)) return _JapaneseWordClass.verb;
    if (_isLikelyIAdjective(word, reading)) {
      return _JapaneseWordClass.iAdjective;
    }
    return _JapaneseWordClass.nominal;
  }

  static bool _containsAny(String value, List<String> needles) {
    for (final needle in needles) {
      if (value.contains(needle)) return true;
    }
    return false;
  }

  static bool _looksLikeExpression(String partOfSpeech) {
    final pos = partOfSpeech.toLowerCase();
    return _containsAny(pos, const ['expression', 'phrase', '表現', '慣用句']);
  }

  static bool _hasNominalRole(String partOfSpeech) {
    final pos = partOfSpeech.toLowerCase();
    return _containsAny(pos, const ['noun', '名詞', '代名詞']);
  }

  static bool _hasNaAdjectiveRole(
    String partOfSpeech,
    String word,
    String reading,
  ) {
    final pos = partOfSpeech.toLowerCase();
    if (_containsAny(pos, const [
      'na-adjective',
      'na adjective',
      'な形容詞',
      '形容動詞',
    ])) {
      return true;
    }
    if (_containsAny(pos, const ['adjective', '形容詞']) &&
        !_containsAny(pos, const ['i-adjective', 'i adjective', 'い形容詞'])) {
      return !_isLikelyIAdjective(word, reading);
    }
    return false;
  }

  static bool _hasSuruVerbRole(String partOfSpeech) {
    final pos = partOfSpeech.toLowerCase();
    return _containsAny(pos, const ['する動詞']);
  }

  static bool _looksLikeVerb(String word, String reading) {
    if (word.endsWith('する') || word == '来る' || word == 'くる') return true;
    final surface = reading.isNotEmpty ? reading : word;
    return _godanRenyou.containsKey(_lastChar(surface)) ||
        surface.endsWith('る');
  }

  static bool _isLikelyIAdjective(String word, String reading) {
    if (!word.endsWith('い')) return false;
    return !_naAdjectiveEndingWithI.contains(word) &&
        !_naAdjectiveEndingWithI.contains(reading);
  }

  static bool _shouldGenerateReadingForms(String word, String reading) {
    return reading.isNotEmpty && reading != word && _isKanaOnly(reading);
  }

  static Iterable<String> _verbSurfaces(String word, String reading) {
    if (word.isEmpty) return const [];
    if (word == 'する') return _suruSurfaces('');
    if (word.endsWith('する')) {
      return _suruCompoundSurfaces(
        word.substring(0, word.length - 'する'.length),
      );
    }
    if (word == '来る' || word == 'くる' || reading == 'くる') {
      return _kuruSurfaces(word);
    }
    if (word == '行く' || word == 'いく' || reading == 'いく') {
      return _ikuSurfaces(word);
    }
    if (word == 'ある') return _aruSurfaces();

    final last = _lastChar(word);
    if (last == 'る' && _isLikelyIchidanVerb(word, reading)) {
      return _ichidanSurfaces(word);
    }
    if (_godanRenyou.containsKey(last)) return _godanSurfaces(word);

    return _suruSurfaces(word);
  }

  static Iterable<String> _suruCompoundSurfaces(String stem) {
    return {..._suruSurfaces(stem), ..._naAdjectiveSurfaces(stem)};
  }

  static Iterable<String> _ichidanSurfaces(String word) {
    final stem = _withoutLastChar(word);
    return {
      word,
      ..._ichidanFormsFromStem(stem),
      ..._ichidanDerivedForms('${stem}られる'),
      ..._ichidanDerivedForms('${stem}れる'),
      ..._ichidanDerivedForms('${stem}させる'),
    };
  }

  static Iterable<String> _ichidanFormsFromStem(String stem) {
    return {
      '${stem}ます',
      '${stem}ました',
      '${stem}ません',
      '${stem}ませんでした',
      '${stem}た',
      '${stem}て',
      '${stem}ない',
      '${stem}なかった',
      '${stem}たい',
      '${stem}たかった',
      '${stem}たくない',
      '${stem}たくなかった',
    };
  }

  static Iterable<String> _ichidanDerivedForms(String dictionaryForm) {
    final stem = _withoutLastChar(dictionaryForm);
    return {
      dictionaryForm,
      '${stem}ます',
      '${stem}ました',
      '${stem}ません',
      '${stem}た',
      '${stem}て',
      '${stem}ない',
      '${stem}なかった',
    };
  }

  static Iterable<String> _godanSurfaces(String word) {
    final stem = _withoutLastChar(word);
    final last = _lastChar(word);
    final renyou = '$stem${_godanRenyou[last]}';
    final negative = '$stem${_godanANegative[last]}';
    final potential = '$stem${_godanEPotential[last]}る';
    final passive = '${negative}れる';
    final causative = '${negative}せる';
    final teTa = _godanTeTaEnding(last);

    return {
      word,
      '${renyou}ます',
      '${renyou}ました',
      '${renyou}ません',
      '${renyou}ませんでした',
      '${renyou}たい',
      '${renyou}たかった',
      '${renyou}たくない',
      '${renyou}たくなかった',
      '$negativeない',
      '$negativeなかった',
      '$stem${teTa.ta}',
      '$stem${teTa.te}',
      ..._ichidanDerivedForms(potential),
      ..._ichidanDerivedForms(passive),
      ..._ichidanDerivedForms(causative),
    };
  }

  static _TeTaEnding _godanTeTaEnding(String last) {
    switch (last) {
      case 'う':
      case 'つ':
      case 'る':
        return const _TeTaEnding(te: 'って', ta: 'った');
      case 'む':
      case 'ぶ':
      case 'ぬ':
        return const _TeTaEnding(te: 'んで', ta: 'んだ');
      case 'く':
        return const _TeTaEnding(te: 'いて', ta: 'いた');
      case 'ぐ':
        return const _TeTaEnding(te: 'いで', ta: 'いだ');
      case 'す':
        return const _TeTaEnding(te: 'して', ta: 'した');
    }
    return const _TeTaEnding(te: '', ta: '');
  }

  static Iterable<String> _ikuSurfaces(String word) {
    final stem = _withoutLastChar(word);
    return {
      word,
      '${stem}きます',
      '${stem}きました',
      '${stem}きません',
      '${stem}きませんでした',
      '${stem}きたい',
      '${stem}きたかった',
      '${stem}きたくない',
      '${stem}かない',
      '${stem}かなかった',
      '${stem}った',
      '${stem}って',
      ..._ichidanDerivedForms('${stem}ける'),
      ..._ichidanDerivedForms('${stem}かれる'),
      ..._ichidanDerivedForms('${stem}かせる'),
    };
  }

  static Iterable<String> _suruSurfaces(String prefix) {
    return {
      '${prefix}する',
      '${prefix}します',
      '${prefix}しました',
      '${prefix}しません',
      '${prefix}しませんでした',
      '${prefix}した',
      '${prefix}して',
      '${prefix}しています',
      '${prefix}していました',
      '${prefix}している',
      '${prefix}していた',
      '${prefix}していて',
      '${prefix}していない',
      '${prefix}していません',
      '${prefix}していなかった',
      '${prefix}していませんでした',
      '${prefix}しておく',
      '${prefix}しておきます',
      '${prefix}しておいた',
      '${prefix}しておいて',
      '${prefix}しなくても',
      '${prefix}しなくて',
      '${prefix}しない',
      '${prefix}しなかった',
      '${prefix}したい',
      '${prefix}したかった',
      '${prefix}したくない',
      '${prefix}したくなかった',
      '${prefix}できる',
      '${prefix}できます',
      '${prefix}できました',
      '${prefix}できない',
      '${prefix}できなかった',
      '${prefix}される',
      '${prefix}されます',
      '${prefix}された',
      '${prefix}されて',
      '${prefix}されない',
      '${prefix}させる',
      '${prefix}させます',
      '${prefix}させた',
      '${prefix}させて',
      '${prefix}させない',
    };
  }

  static Iterable<String> _kuruSurfaces(String word) {
    if (word == 'くる') {
      return {
        'くる',
        'きます',
        'きました',
        'きません',
        'きませんでした',
        'きた',
        'きて',
        'こない',
        'こなかった',
        'きたい',
        'きたかった',
        'きたくない',
        'こられる',
        'こられます',
        'こられた',
        'これる',
        'これます',
        'こさせる',
        'こさせます',
      };
    }
    return {
      '来る',
      '来ます',
      '来ました',
      '来ません',
      '来ませんでした',
      '来た',
      '来て',
      '来ない',
      '来なかった',
      '来たい',
      '来たかった',
      '来たくない',
      '来られる',
      '来られます',
      '来られた',
      '来れる',
      '来れます',
      '来させる',
      '来させます',
      'くる',
      'きます',
      'きました',
      'きた',
      'きて',
      'こない',
    };
  }

  static Iterable<String> _aruSurfaces() {
    return const {
      'ある',
      'あります',
      'ありました',
      'ありません',
      'ありませんでした',
      'あった',
      'あって',
      'ない',
      'なかった',
    };
  }

  static Iterable<String> _iAdjectiveSurfaces(String word) {
    if (!word.endsWith('い')) return {word};
    if (word == 'いい' || word == '良い' || word == 'よい') {
      return const {
        'いい',
        '良い',
        'よい',
        'よかった',
        'よくない',
        'よくなかった',
        'よくて',
        'よく',
        'よければ',
      };
    }

    final stem = word.substring(0, word.length - 'い'.length);
    return {
      word,
      '${stem}かった',
      '${stem}くない',
      '${stem}くなかった',
      '${stem}くて',
      '${stem}く',
      '${stem}ければ',
      '${stem}すぎる',
    };
  }

  static Iterable<String> _naAdjectiveSurfaces(String word) {
    final base = _naAdjectiveBase(word);
    return {
      base,
      '${base}だった',
      '${base}でした',
      '${base}ではない',
      '${base}じゃない',
      '${base}ではありません',
      '${base}じゃありません',
      '${base}ではなかった',
      '${base}じゃなかった',
      '${base}に',
      '${base}な',
    };
  }

  static String _naAdjectiveBase(String word) {
    return word.endsWith('な') ? word.substring(0, word.length - 1) : word;
  }

  static Iterable<String> _expressionSurfaces(String word) {
    return {word, word.replaceAll(' ', ''), word.replaceAll('　', '')};
  }

  static bool _canBehaveAsSuruStem(String word) {
    if (word.length < 2) return false;
    return RegExp(r'[\u3400-\u9fff\u30a0-\u30ffー]').hasMatch(word);
  }

  static bool _canUseReadingAsSuruStem(String word, String reading) {
    return _canBehaveAsSuruStem(word) &&
        reading.length >= 2 &&
        _isKanaOnly(reading);
  }

  static bool _isLikelyIchidanVerb(String word, String reading) {
    if (_godanRuExceptions.contains(word) ||
        _godanRuExceptions.contains(reading)) {
      return false;
    }

    final surface = reading.endsWith('る') ? reading : word;
    if (!surface.endsWith('る') || surface.length < 2) return false;
    final previous = surface.substring(surface.length - 2, surface.length - 1);
    return _ichidanPreviousKana.contains(previous);
  }

  static bool _overlapsExisting(
    List<JapaneseHighlightRange> ranges,
    int start,
    int end,
  ) {
    for (final range in ranges) {
      if (start < range.end && end > range.start) return true;
    }
    return false;
  }

  static bool _hasSafeBoundaries(
    String sentence,
    int start,
    int end,
    _SurfaceCandidate candidate,
  ) {
    if (candidate.boundary == _CandidateBoundary.inflecting) return true;
    if (candidate.boundary == _CandidateBoundary.suruInflecting) {
      return _safeSuruInflectionStart(sentence, start);
    }
    return _safeNominalStart(sentence, start, candidate.surface.length) &&
        _safeNominalEnd(sentence, end, candidate.surface.length);
  }

  static bool _safeSuruInflectionStart(String sentence, int start) {
    if (start == 0) return true;
    final previous = sentence.substring(start - 1, start);
    if (_isPunctuationOrSpace(previous)) return true;
    if (_standaloneBeforeParticles.contains(previous)) return true;
    return _endsWithAny(sentence, start, _standaloneBeforeMultiParticles);
  }

  static bool _safeNominalStart(String sentence, int start, int length) {
    if (start == 0) return true;
    final previous = sentence.substring(start - 1, start);
    if (_isPunctuationOrSpace(previous)) return true;
    if (_standaloneBeforeParticles.contains(previous)) return true;
    if (length >= 2 && !_isKanjiOrKatakana(previous)) return true;
    return false;
  }

  static bool _safeNominalEnd(String sentence, int end, int length) {
    if (end >= sentence.length) return true;
    final next = sentence.substring(end, end + 1);
    if (_isPunctuationOrSpace(next)) return true;
    if (_startsWithAny(
      sentence,
      end,
      _standaloneAfterParticlesAndAuxiliaries,
    )) {
      return true;
    }
    if (length >= 2) return true;
    return false;
  }

  static bool _startsWithAny(String value, int start, List<String> needles) {
    for (final needle in needles) {
      if (value.startsWith(needle, start)) return true;
    }
    return false;
  }

  static bool _endsWithAny(String value, int end, List<String> needles) {
    for (final needle in needles) {
      if (end >= needle.length &&
          value.substring(end - needle.length, end) == needle) {
        return true;
      }
    }
    return false;
  }

  static bool _isPunctuationOrSpace(String value) {
    return RegExp(r'^[\s、。！？!?「」『』（）()[\]{}・….,;:：；]$').hasMatch(value);
  }

  static bool _isKanjiOrKatakana(String value) {
    return RegExp(r'^[\u3400-\u9fff\u30a0-\u30ffー]$').hasMatch(value);
  }

  static bool _isKanaOnly(String value) {
    return RegExp(r'^[\u3040-\u309f\u30a0-\u30ffー]+$').hasMatch(value);
  }

  static String _lastChar(String value) {
    if (value.isEmpty) return '';
    return value.substring(value.length - 1);
  }

  static String _withoutLastChar(String value) {
    if (value.isEmpty) return '';
    return value.substring(0, value.length - 1);
  }

  static const Map<String, String> _godanRenyou = {
    'う': 'い',
    'く': 'き',
    'ぐ': 'ぎ',
    'す': 'し',
    'つ': 'ち',
    'ぬ': 'に',
    'ぶ': 'び',
    'む': 'み',
    'る': 'り',
  };

  static const Map<String, String> _godanANegative = {
    'う': 'わ',
    'く': 'か',
    'ぐ': 'が',
    'す': 'さ',
    'つ': 'た',
    'ぬ': 'な',
    'ぶ': 'ば',
    'む': 'ま',
    'る': 'ら',
  };

  static const Map<String, String> _godanEPotential = {
    'う': 'え',
    'く': 'け',
    'ぐ': 'げ',
    'す': 'せ',
    'つ': 'て',
    'ぬ': 'ね',
    'ぶ': 'べ',
    'む': 'め',
    'る': 'れ',
  };

  static const Set<String> _ichidanPreviousKana = {
    'い',
    'き',
    'ぎ',
    'し',
    'じ',
    'ち',
    'ぢ',
    'に',
    'ひ',
    'び',
    'ぴ',
    'み',
    'り',
    'え',
    'け',
    'げ',
    'せ',
    'ぜ',
    'て',
    'で',
    'ね',
    'へ',
    'べ',
    'ぺ',
    'め',
    'れ',
  };

  static const Set<String> _godanRuExceptions = {
    '帰る',
    'かえる',
    '入る',
    'はいる',
    '走る',
    'はしる',
    '知る',
    'しる',
    '切る',
    'きる',
    '要る',
    'いる',
    '喋る',
    'しゃべる',
    '滑る',
    'すべる',
    '蹴る',
    'ける',
    '減る',
    'へる',
    '焦る',
    'あせる',
    '握る',
    'にぎる',
    '限る',
    'かぎる',
  };

  static const Set<String> _naAdjectiveEndingWithI = {
    '嫌い',
    'きらい',
    '綺麗',
    '奇麗',
    'きれい',
    '丁寧',
    'ていねい',
    '有名',
    'ゆうめい',
  };

  static const Set<String> _standaloneBeforeParticles = {
    'は',
    'が',
    'を',
    'に',
    'へ',
    'で',
    'と',
    'も',
    'や',
    'の',
    'か',
  };

  static const List<String> _standaloneBeforeMultiParticles = [
    'から',
    'まで',
    'より',
    'だけ',
    'には',
    'では',
    'でも',
    'なら',
  ];

  static const List<String> _suruContinuations = [
    'していませんでした',
    'していなかった',
    'していました',
    'しています',
    'していません',
    'していない',
    'しておきます',
    'しておいた',
    'しておいて',
    'している',
    'していた',
    'していて',
    'しなくても',
    'しなくて',
    'しました',
    'しませんでした',
    'しません',
    'します',
    'したくなかった',
    'したかった',
    'したくない',
    'しなかった',
    'したい',
    'しない',
    'した',
    'して',
    'する',
  ];

  static const List<String> _naAdjectiveContinuations = [
    'ではありません',
    'じゃありません',
    'ではなかった',
    'じゃなかった',
    'ではない',
    'じゃない',
    'だった',
    'でした',
    'では',
    'じゃ',
    'な',
    'に',
  ];

  static const List<String> _standaloneAfterParticlesAndAuxiliaries = [
    'ではありません',
    'じゃありません',
    'ではない',
    'じゃない',
    'でした',
    'だった',
    'です',
    'だ',
    'では',
    'じゃ',
    'から',
    'まで',
    'より',
    'だけ',
    'しか',
    'ほど',
    'くらい',
    'ぐらい',
    'こそ',
    'など',
    'は',
    'が',
    'を',
    'に',
    'へ',
    'で',
    'と',
    'も',
    'や',
    'の',
    'か',
  ];
}

enum _CandidateBoundary { inflecting, suruInflecting, nominal }

class _SurfaceCandidate {
  final String surface;
  final _CandidateBoundary boundary;

  const _SurfaceCandidate(this.surface, this.boundary);
}

class _TeTaEnding {
  final String te;
  final String ta;

  const _TeTaEnding({required this.te, required this.ta});
}
