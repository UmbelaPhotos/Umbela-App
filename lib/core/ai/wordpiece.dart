/// The tokenizer of the multilingual text model (BERT WordPiece, cased).
class WordPiece {
  WordPiece(String vocab) {
    final lines = vocab.split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].isNotEmpty) _ids[lines[i]] = i;
    }
  }

  static const maxTokens = 128;
  static const _maxWord = 100;

  final _ids = <String, int>{};

  static final _space = RegExp(r'\s', unicode: true);
  static final _control = RegExp(r'[\p{Cc}\p{Cf}]', unicode: true);
  static final _punctuation = RegExp(r'[!-/:-@\[-`{-~]|\p{P}', unicode: true);

  static bool _isChinese(int c) =>
      (c >= 0x4E00 && c <= 0x9FFF) ||
      (c >= 0x3400 && c <= 0x4DBF) ||
      (c >= 0x20000 && c <= 0x2A6DF) ||
      (c >= 0x2A700 && c <= 0x2CEAF) ||
      (c >= 0xF900 && c <= 0xFAFF) ||
      (c >= 0x2F800 && c <= 0x2FA1F);

  List<String> _words(String text) {
    final words = <String>[];
    final word = StringBuffer();
    void end() {
      if (word.isNotEmpty) words.add(word.toString());
      word.clear();
    }

    for (final rune in text.runes) {
      final c = String.fromCharCode(rune);
      if (_space.hasMatch(c)) {
        end();
      } else if (rune == 0 || rune == 0xFFFD || _control.hasMatch(c)) {
        continue;
      } else if (_isChinese(rune) || _punctuation.hasMatch(c)) {
        end();
        words.add(c);
      } else {
        word.write(c);
      }
    }
    end();
    return words;
  }

  List<int> _pieces(String word) {
    final runes = word.runes.toList();
    final unknown = [_ids['[UNK]']!];
    if (runes.length > _maxWord) return unknown;
    final out = <int>[];
    for (var at = 0; at < runes.length;) {
      int? id;
      var end = runes.length;
      for (; end > at; end--) {
        final piece = String.fromCharCodes(runes, at, end);
        id = _ids[at > 0 ? '##$piece' : piece];
        if (id != null) break;
      }
      if (id == null) return unknown;
      out.add(id);
      at = end;
    }
    return out;
  }

  List<int> encode(String text) {
    final ids = [for (final word in _words(text)) ..._pieces(word)];
    if (ids.length > maxTokens - 2) ids.length = maxTokens - 2;
    return [_ids['[CLS]']!, ...ids, _ids['[SEP]']!];
  }
}
