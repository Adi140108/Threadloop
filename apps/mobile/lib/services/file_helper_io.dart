import 'dart:io';

bool fileExistsSync(String path) => File(path).existsSync();

Future<int> getFileSizeBytes(String path) async {
  final file = File(path);
  return await file.exists() ? await file.length() : 0;
}
