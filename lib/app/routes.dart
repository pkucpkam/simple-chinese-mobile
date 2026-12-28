/// Đường dẫn route, tách riêng để màn hình không phải import router.
abstract final class Routes {
  static const learn = '/learn';
  static const review = '/review';
  static const dictionary = '/dictionary';
  static const me = '/me';

  static const wordPattern = '/word/:id';

  static const sessionPattern = '/session/:mode';
  static String session(String mode, {int? limit}) => Uri(
        path: '/session/$mode',
        queryParameters: limit == null ? null : {'limit': '$limit'},
      ).toString();
  static String word(String id) => '/word/$id';

  static const lessonPattern = '/lesson/:id';
  static String lesson(String id) => '/lesson/$id';
  static const writePattern = '/write/:id';
  static String write(String wordId) => '/write/$wordId';

  static const pronunciation = '/pronunciation';
  static const pinyinChart = '/pronunciation/chart';
  static const drillPattern = '/pronunciation/drill/:kind';
  static String drill(String kind) => '/pronunciation/drill/$kind';
  static const recordPath = '/pronunciation/record';
  static String record({required String hanzi, required String pinyin}) =>
      Uri(path: recordPath, queryParameters: {'hanzi': hanzi, 'pinyin': pinyin})
          .toString();

  static const daily = '/daily';
  static const reflex = '/reflex';
  static const sentencesPattern = '/sentences/:skill';
  static String sentences(String skill, {String? level, int? size}) =>
      Uri(path: '/sentences/$skill', queryParameters: {
        'level': ?level,
        if (size != null) 'size': '$size',
      }).toString();
  static const shadowing = '/shadowing';
  static const shadowingPattern = '/shadowing/:id';
  static String shadowingLesson(String lessonId) => '/shadowing/$lessonId';

  static const decks = '/decks';
  static const deckPattern = '/decks/:id';
  static String deck(String id) => '/decks/$id';
  static const practicePattern = '/decks/:id/practice/:mode';
  static String practice(String deckId, String mode, {int? limit, bool weakOnly = false}) =>
      Uri(path: '/decks/$deckId/practice/$mode', queryParameters: {
        if (limit != null) 'limit': '$limit',
        if (weakOnly) 'weak': '1',
      }).toString();
}
