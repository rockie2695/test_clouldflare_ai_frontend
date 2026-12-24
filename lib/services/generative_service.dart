import '../models/prompt_options.dart';

String generateFinalPrompt({
  required String prompt,
  required List<PromptOption> styles,
  required List<PromptOption> artists,
  required List<PromptOption> commonWords,
  required Set<String> selectedStyles,
  required Set<String> selectedArtists,
  required Set<String> selectedCommonWords,
}) {
  final basePrompt = prompt.trim();
  final stylePrompts = styles
      .where((style) => selectedStyles.contains(style.id))
      .map((style) => style.promptEn);
  final artistPrompts = artists
      .where((artist) => selectedArtists.contains(artist.id))
      .map((artist) => artist.promptEn);
  final commonWordPrompts = commonWords
      .where((word) => selectedCommonWords.contains(word.id))
      .map((word) => word.promptEn);

  return [
    basePrompt,
    ...stylePrompts,
    ...artistPrompts,
    ...commonWordPrompts,
  ].where((part) => part.isNotEmpty).join(', ');
}
