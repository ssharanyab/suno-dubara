/// Device capabilities (speech, audio playback, background/foreground): the browser on the web,
/// native plugins on Android and iOS. The stub keeps other platforms compiling.
library;

export 'browser_stub.dart'
    if (dart.library.js_interop) 'browser_web.dart'
    if (dart.library.io) 'browser_native.dart';
