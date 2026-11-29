import 'dart:async';

/// Returns true when the browser has a voice for [lang] ("hi" or "en").
Future<bool> hasVoiceFor(String lang) async => false;

/// Speaks [text] with the browser voice and completes when playback ends.
Future<void> speakWithBrowser(String text, String lang) async {}

/// Plays base64 audio and completes when playback ends.
Future<void> playAudio(String base64, String contentType) async {}

void stopAllPlayback() {}

bool get pageHidden => false;

Stream<bool> get pageVisibilityChanges => const Stream.empty();
