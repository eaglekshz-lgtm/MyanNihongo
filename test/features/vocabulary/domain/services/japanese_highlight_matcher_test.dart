import 'package:flutter_test/flutter_test.dart';
import 'package:myan_nihongo/features/vocabulary/domain/services/japanese_highlight_matcher.dart';

void main() {
  group('JapaneseHighlightMatcher', () {
    test('matches ichidan verb conjugations', () {
      expect(
        _highlighted(
          target: '食べる',
          reading: 'たべる',
          partOfSpeech: 'verb',
          sentence: '昨日ラーメンを食べました。',
        ),
        ['食べました'],
      );
      expect(
        _highlighted(
          target: '食べる',
          reading: 'たべる',
          partOfSpeech: 'verb',
          sentence: '野菜を食べない日もあります。',
        ),
        ['食べない'],
      );
      expect(
        _highlighted(
          target: '食べる',
          reading: 'たべる',
          partOfSpeech: 'verb',
          sentence: '今日は寿司を食べたいです。',
        ),
        ['食べたい'],
      );
    });

    test('matches godan verb conjugations and the 行く exception', () {
      expect(
        _highlighted(
          target: '行く',
          reading: 'いく',
          partOfSpeech: 'verb',
          sentence: '週末、京都へ行った。',
        ),
        ['行った'],
      );
      expect(
        _highlighted(
          target: '行く',
          reading: 'いく',
          partOfSpeech: 'verb',
          sentence: '駅まで一緒に行ってください。',
        ),
        ['行って'],
      );
      expect(
        _highlighted(
          target: '行く',
          reading: 'いく',
          partOfSpeech: 'verb',
          sentence: '明日は学校に行かない。',
        ),
        ['行かない'],
      );
      expect(
        _highlighted(
          target: '行く',
          reading: 'いく',
          partOfSpeech: 'verb',
          sentence: '一人で病院に行けます。',
        ),
        ['行けます'],
      );
    });

    test('matches i-adjective transformations', () {
      expect(
        _highlighted(
          target: '高い',
          reading: 'たかい',
          partOfSpeech: 'i-adjective',
          sentence: 'このかばんは高かった。',
        ),
        ['高かった'],
      );
      expect(
        _highlighted(
          target: '高い',
          reading: 'たかい',
          partOfSpeech: 'i-adjective',
          sentence: '思ったほど高くないです。',
        ),
        ['高くない'],
      );
      expect(
        _highlighted(
          target: '高い',
          reading: 'たかい',
          partOfSpeech: 'i-adjective',
          sentence: '値段が高くて買えません。',
        ),
        ['高くて'],
      );
      expect(
        _highlighted(
          target: '高い',
          reading: 'たかい',
          partOfSpeech: 'i-adjective',
          sentence: '山が高く見える。',
        ),
        ['高く'],
      );
    });

    test('matches na-adjective transformations', () {
      expect(
        _highlighted(
          target: '静か',
          reading: 'しずか',
          partOfSpeech: 'na-adjective',
          sentence: '昨日の図書館は静かだった。',
        ),
        ['静かだった'],
      );
      expect(
        _highlighted(
          target: '静か',
          reading: 'しずか',
          partOfSpeech: 'na-adjective',
          sentence: 'この部屋は静かではない。',
        ),
        ['静かではない'],
      );
      expect(
        _highlighted(
          target: '静か',
          reading: 'しずか',
          partOfSpeech: 'na-adjective',
          sentence: '静かな場所で勉強したい。',
        ),
        ['静かな'],
      );
      expect(
        _highlighted(
          target: '静か',
          reading: 'しずか',
          partOfSpeech: 'na-adjective',
          sentence: '先生は静かに話した。',
        ),
        ['静かに'],
      );
      expect(
        _highlighted(
          target: '綺麗',
          reading: 'きれい',
          partOfSpeech: '形容詞',
          sentence: '部屋がとても綺麗だった。',
        ),
        ['綺麗だった'],
      );
    });

    test('matches irregular verbs', () {
      expect(
        _highlighted(
          target: 'する',
          reading: 'する',
          partOfSpeech: 'verb',
          sentence: '宿題をした後で寝ました。',
        ),
        ['した'],
      );
      expect(
        _highlighted(
          target: 'する',
          reading: 'する',
          partOfSpeech: 'verb',
          sentence: '明日までにそれをしておきます。',
        ),
        ['しておきます'],
      );
      expect(
        _highlighted(
          target: '来る',
          reading: 'くる',
          partOfSpeech: 'verb',
          sentence: '友達が家に来た。',
        ),
        ['来た'],
      );
      expect(
        _highlighted(
          target: '来る',
          reading: 'くる',
          partOfSpeech: 'verb',
          sentence: 'またここに来たいです。',
        ),
        ['来たい'],
      );
    });

    test('matches compound suru verbs', () {
      expect(
        _highlighted(
          target: '勉強する',
          reading: 'べんきょうする',
          partOfSpeech: 'verb',
          sentence: '昨日は三時間勉強しました。',
        ),
        ['勉強しました'],
      );
      expect(
        _highlighted(
          target: '勉強する',
          reading: 'べんきょうする',
          partOfSpeech: 'verb',
          sentence: '静かな場所で勉強したい。',
        ),
        ['勉強したい'],
      );
      expect(
        _highlighted(
          target: '心配する',
          reading: 'しんぱいする',
          partOfSpeech: 'verb',
          sentence: '将来が心配です。',
        ),
        ['心配'],
      );
      expect(
        _highlighted(
          target: '心配します',
          reading: 'しんぱいします',
          partOfSpeech: '動詞',
          sentence: '将来が心配です。',
        ),
        ['心配'],
      );
      expect(
        _highlighted(
          target: '心配（する）',
          reading: 'しんぱいする',
          partOfSpeech: '動詞',
          sentence: '将来が心配です。',
        ),
        ['心配'],
      );
    });

    test('matches suru-compatible noun and na-adjective stems like 心配', () {
      expect(
        _highlighted(
          target: '心配',
          reading: 'しんぱい',
          partOfSpeech: '形容詞',
          sentence: '将来が心配です。',
        ),
        ['心配'],
      );
      expect(
        _highlighted(
          target: '心配です',
          reading: 'しんぱい',
          partOfSpeech: '形容詞',
          sentence: '将来が心配です。',
        ),
        ['心配'],
      );
      expect(
        _highlighted(
          target: '心配な',
          reading: 'しんぱい',
          partOfSpeech: '形容詞',
          sentence: '将来が心配です。',
        ),
        ['心配'],
      );
      expect(
        _highlighted(
          target: '心配',
          reading: 'しんぱい',
          partOfSpeech: '名詞・動詞',
          sentence: '将来が心配です。',
        ),
        ['心配'],
      );
      expect(
        _highlighted(
          target: '心配',
          reading: 'しんぱい',
          partOfSpeech: '名詞・する動詞',
          sentence: '将来が心配です。',
        ),
        ['心配'],
      );
      expect(
        _highlighted(
          target: '心配',
          reading: 'しんぱい',
          partOfSpeech: '名詞・動詞',
          sentence: '将来のことを心配しています。',
        ),
        ['心配しています'],
      );
      expect(
        _highlighted(
          target: '心配',
          reading: 'しんぱい',
          partOfSpeech: 'noun',
          sentence: '母はいつも私のことを心配しています。',
        ),
        ['心配しています'],
      );
      expect(
        _highlighted(
          target: '心配',
          reading: 'しんぱい',
          partOfSpeech: '名詞',
          sentence: 'そんなに心配しないでください。',
        ),
        ['心配しない'],
      );
      expect(
        _highlighted(
          target: '心配',
          reading: 'しんぱい',
          partOfSpeech: '形容詞',
          sentence: '試験の結果が心配だった。',
        ),
        ['心配だった'],
      );
      expect(
        _highlighted(
          target: '心配',
          reading: 'しんぱい',
          partOfSpeech: 'na-adjective',
          sentence: '心配なことがあれば相談してください。',
        ),
        ['心配な'],
      );
      expect(
        _highlighted(
          target: '心配',
          reading: 'しんぱい',
          partOfSpeech: '形容詞',
          sentence: 'そんなにしんぱいしなくても大丈夫です。',
        ),
        ['しんぱいしなくても'],
      );
    });

    test('matches nouns, adverbs, compounds, and kana readings', () {
      expect(
        _highlighted(
          target: '学校',
          reading: 'がっこう',
          partOfSpeech: 'noun',
          sentence: '明日は学校に行きます。',
        ),
        ['学校'],
      );
      expect(
        _highlighted(
          target: 'ゆっくり',
          reading: 'ゆっくり',
          partOfSpeech: 'adverb',
          sentence: 'ゆっくり歩いてください。',
        ),
        ['ゆっくり'],
      );
      expect(
        _highlighted(
          target: '乗り物',
          reading: 'のりもの',
          partOfSpeech: 'noun',
          sentence: 'この乗り物は便利です。',
        ),
        ['乗り物'],
      );
      expect(
        _highlighted(
          target: '花火大会',
          reading: 'はなびたいかい',
          partOfSpeech: '名詞',
          sentence: '昨日、花火大会に行きました。',
        ),
        ['花火大会'],
      );
      expect(
        _highlighted(
          target: '花火',
          reading: 'はなび',
          partOfSpeech: '名詞',
          sentence: '昨日、花火大会に行きました。',
        ),
        ['花火'],
      );
      expect(
        _highlighted(
          target: '食べる',
          reading: 'たべる',
          partOfSpeech: 'verb',
          sentence: 'ひらがなで「たべました」と書いた。',
        ),
        ['たべました'],
      );
    });

    test('uses exact full-word matches before conservative fallbacks', () {
      expect(
        _highlighted(
          target: '学校',
          reading: 'がっこう',
          partOfSpeech: 'noun',
          sentence: '小学校の先生です。',
        ),
        ['学校'],
      );
      expect(
        _highlighted(
          target: '大会',
          reading: 'たいかい',
          partOfSpeech: '名詞',
          sentence: '昨日、花火大会に行きました。',
        ),
        ['大会'],
      );
      expect(
        _highlighted(
          target: '物',
          reading: 'もの',
          partOfSpeech: 'noun',
          sentence: '乗り物が好きです。',
        ),
        isEmpty,
      );
    });

    test('avoids one-character false positives inside longer words', () {
      expect(
        _highlighted(
          target: '日',
          reading: 'ひ',
          partOfSpeech: 'noun',
          sentence: '日本に行きます。',
        ),
        isEmpty,
      );
      expect(
        _highlighted(
          target: '日本',
          reading: 'にほん',
          partOfSpeech: 'noun',
          sentence: '日本に行きます。',
        ),
        ['日本'],
      );
    });
  });
}

List<String> _highlighted({
  required String target,
  required String reading,
  required String partOfSpeech,
  required String sentence,
}) {
  final ranges = JapaneseHighlightMatcher.findRanges(
    sentence: sentence,
    target: target,
    reading: reading,
    partOfSpeech: partOfSpeech,
    dictionaryForm: target,
  );
  return ranges
      .map((range) => sentence.substring(range.start, range.end))
      .toList();
}
