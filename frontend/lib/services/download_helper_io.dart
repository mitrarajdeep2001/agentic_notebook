import 'dart:io';
import 'dart:typed_data';

Future<String> platformSaveBytes(
  Uint8List bytes,
  String filename,
  String mimeType,
) async {
  final dir = Directory.systemTemp;
  final file = File('${dir.path}${Platform.pathSeparator}$filename');
  await file.writeAsBytes(bytes);
  return 'Saved to ${file.path}';
}
