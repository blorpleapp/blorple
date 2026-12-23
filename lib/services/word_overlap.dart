import 'bm25_scorer.dart';

/// Compares short texts by the words that carry meaning.
///
/// Endings are ignored ("prefer" and "prefers" match). Chinese and Japanese
/// are written without spaces, so they are compared by pairs of characters.
class WordOverlap {
  const WordOverlap._();

  static final RegExp _unspaced = RegExp(
    r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]',
    unicode: true,
  );
  static final RegExp _sentenceEnd = RegExp(r'(?<=[.!?。！？\n])\s*');
  static final RegExp _question = RegExp(r'[?？]\s*$');

  static const _questionStarts = {
    'what', 'whats', 'which', 'who', 'whos', 'whom', 'whose', 'how', 'when', //
    'where', 'why', 'do', 'does', 'did', 'can', 'could', 'will', 'would',
    'should', 'is', 'are', 'am', 'was', 'were', 'has', 'have',
  };

  /// Words before the one that shows what a sentence is.
  static const _openers = {
    'now', 'then', 'please', 'ok', 'okay', 'thanks', 'and', 'so', 'also', //
    'hi', 'hello', 'hey',
  };

  static const _requestStarts = {
    'write', 'list', 'give', 'make', 'create', 'generate', 'explain', //
    'describe', 'summarize', 'summarise', 'translate', 'show', 'draft',
    'compare', 'calculate', 'solve', 'fix', 'rewrite', 'find', 'search',
    'suggest', 'help', 'continue', 'plan', 'tell',
  };

  /// A request with one of these can still say something about the person.
  static const _aboutThePerson = {
    'i', 'im', 'my', 'we', 'our', 'always', 'never', //
  };

  /// Words that say little about the subject, also used to word a fact.
  static const _fillers = {
    'a', 'an', 'the', 'i', 'im', 'me', 'my', 'mine', 'you', 'your', 'he', //
    'she', 'it', 'its', 'we', 'our', 'they', 'their', 'user', 'users', 's',
    'm', 've', 'is', 'am', 'are', 'was', 'be', 'been', 'being', 'has', 'have',
    'had', 'do', 'does', 'did', 'to', 'of', 'in', 'on', 'at', 'for', 'from',
    'with', 'by', 'as', 'and', 'or', 'but', 'that', 'this', 'there', 'what',
    'which', 'who', 'how', 'when', 'where', 'why', 'can', 'could', 'will',
    'would', 'should', 'please', 'about', 'know', 'remember', 'tell',
    'called', 'named',
  };

  /// [text] without its questions and requests.
  static String statements(String text) =>
      text.split(_sentenceEnd).where((sentence) {
        if (sentence.trim().isEmpty || _question.hasMatch(sentence)) {
          return false;
        }
        final words = Bm25Scorer.tokenize(sentence);
        final first =
            words.where((word) => !_openers.contains(word)).firstOrNull;
        if (first == null || _questionStarts.contains(first)) return false;
        return !_requestStarts.contains(first) ||
            words.any(_aboutThePerson.contains);
      }).join(' ');

  static List<String> contentWords(String text) => [
        for (final word in Bm25Scorer.tokenize(text))
          if (!_fillers.contains(word)) word,
      ];

  /// Whether a content word of [query] occurs in [text].
  static bool shares(String query, String text) {
    final words = Bm25Scorer.tokenize(text);
    return contentWords(query).any((word) => _hasWord(word, words, text, 0.3));
  }

  /// Whether [claim] says only what [source] says.
  static bool isGrounded(String claim, String source) {
    final words = Bm25Scorer.tokenize(source);
    final claimed = contentWords(claim);
    return claimed.isNotEmpty &&
        claimed.every((word) => _hasWord(word, words, source, 0.5));
  }

  static bool _hasWord(
    String word,
    List<String> words,
    String text,
    double minimumPairs,
  ) {
    if (_unspaced.hasMatch(word) && word.length > 1) {
      var found = 0;
      for (var i = 0; i < word.length - 1; i++) {
        if (text.contains(word.substring(i, i + 2))) found++;
      }
      return found / (word.length - 1) >= minimumPairs;
    }
    return words.any((other) => _sameWord(word, other));
  }

  static bool _sameWord(String left, String right) {
    if (left == right) return true;
    final short = left.length <= right.length ? left : right;
    final long = left.length <= right.length ? right : left;
    if (short.length < 3) return false;
    if (long.length - short.length > (short.length > 3 ? 3 : 1)) return false;
    if (long.startsWith(short)) return true;
    // "live" and "living", "study" and "studies".
    return short.length > 3 &&
        long.length > short.length &&
        (short.endsWith('e') || short.endsWith('y')) &&
        long.startsWith(short.substring(0, short.length - 1));
  }
}
