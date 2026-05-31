// Reads a file's bytes by path. Uses dart:io on native platforms and a
// no-op stub on web (where there's no filesystem path access).
export 'file_loader_stub.dart'
    if (dart.library.io) 'file_loader_io.dart';
