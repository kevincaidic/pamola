enum SpeechLanguage {
  english('en', 'English', 'EN'),
  tagalog('fil', 'Tagalog', 'TL'),
  cebuano('ceb', 'Cebuano', 'CEB');

  const SpeechLanguage(this.code, this.label, this.shortLabel);
  final String code, label, shortLabel;

  bool matchesLocale(String locale) {
    final code = locale.toLowerCase().replaceAll('_', '-').split('-').first;
    return switch (this) {
      english => code == 'en' || code == 'eng',
      tagalog => code == 'fil' || code == 'tl' || code == 'tgl',
      cebuano => code == 'ceb',
    };
  }

  static SpeechLanguage fromCode(String? code) => values.firstWhere(
    (language) => language.code == code,
    orElse: () => english,
  );
}
