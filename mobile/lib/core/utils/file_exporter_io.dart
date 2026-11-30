import 'dart:convert';
import 'dart:io';

Future<String?> saveTextFile({
  required String fileName,
  required String content,
  required String mimeType,
}) async {
  Directory targetDir = Directory.systemTemp;
  if (Platform.isAndroid) {
    final downloads = Directory('/storage/emulated/0/Download');
    try {
      if (await downloads.exists()) {
        final testFile = File('${downloads.path}/.foxio_probe_${DateTime.now().microsecondsSinceEpoch}');
        await testFile.writeAsString('ok');
        await testFile.delete();
        targetDir = downloads;
      }
    } on FileSystemException {
      targetDir = Directory.systemTemp;
    }
  }

  final separator = Platform.pathSeparator;
  final outPath = '${targetDir.path}$separator$fileName';
  final file = File(outPath);
  await file.writeAsString(content, encoding: utf8, flush: true);
  return file.path;
}
