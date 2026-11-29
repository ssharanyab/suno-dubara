/// Browser-only capabilities (speech synthesis, audio playback, page visibility).
/// The stub keeps widget tests runnable on the Dart VM.
library;

export 'browser_stub.dart' if (dart.library.js_interop) 'browser_web.dart';
