import 'dart:io';
import 'dart:typed_data';

/// Native implementation: read the file's bytes from disk.
Future<Uint8List?> readFileBytes(String path) async {
  final file = File(path);
  if (await file.exists()) {
    return file.readAsBytes();
  }
  return null;
}
