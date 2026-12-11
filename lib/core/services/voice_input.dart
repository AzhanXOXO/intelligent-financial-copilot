import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

import '../api/api_client.dart';

/// Listens once and returns what was said (null if nothing was heard).
/// [onWords] receives the words as they are recognised.
typedef VoiceListener = Future<String?> Function(
  String localeId,
  void Function(String) onWords,
);

final SpeechToText _speech = SpeechToText();
bool _ready = false;

/// Android speech recognition. It asks for the microphone permission the
/// first time and stops by itself after a short pause.
Future<String?> listenOnce(
  String localeId,
  void Function(String) onWords,
) async {
  if (!_ready) {
    _ready = await _speech.initialize();
    if (!_ready) {
      throw ApiException(
        'Allow microphone access and make sure speech recognition is available on this phone.',
      );
    }
  }
  final done = Completer<String?>();
  var words = '';
  void finish() {
    if (!done.isCompleted) done.complete(words.trim().isEmpty ? null : words);
  }

  _speech.statusListener = (status) {
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      // The final result can arrive just after the status change.
      Future.delayed(const Duration(milliseconds: 400), finish);
    }
  };
  _speech.errorListener = (error) {
    if (error.errorMsg == 'error_no_match' ||
        error.errorMsg == 'error_speech_timeout') {
      finish();
    } else if (!done.isCompleted) {
      done.completeError(
        ApiException(
          'Could not hear that. Check the microphone and try again.',
        ),
      );
    }
  };
  await _speech.listen(
    onResult: (result) {
      words = result.recognizedWords;
      onWords(words);
      if (result.finalResult) finish();
    },
    listenOptions: SpeechListenOptions(
      localeId: localeId,
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      cancelOnError: true,
      listenMode: ListenMode.dictation,
    ),
  );
  return done.future;
}

/// Stops listening early; the words heard so far are kept.
Future<void> stopListening() => _speech.stop();
