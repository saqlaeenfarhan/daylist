import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

class BackupFileService {
  const BackupFileService();

  Future<bool> exportJsonFile(String jsonContent) async {
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final fileName = 'daylist-backup-$stamp.json';
    final bytes = Uint8List.fromList(utf8.encode(jsonContent));

    final file = XFile.fromData(
      bytes,
      mimeType: 'application/json',
      name: fileName,
    );

    final result = await SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [fileName],
        subject: 'Daylist Backup ($stamp)',
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  Future<String?> pickAndReadJsonFile() async {
    final result = await FilePicker.pickFiles(
      dialogTitle: 'Select Daylist Backup (.json)',
      type: FileType.custom,
      allowedExtensions: const ['json'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.single;
    final bytes = picked.bytes;
    if (bytes == null || bytes.isEmpty) {
      throw const FormatException('Could not read bytes from selected file.');
    }
    return utf8.decode(bytes);
  }
}
