import 'dart:convert';
import 'dart:io';

import 'package:cornercut/features/data_transfer/domain/transfer_models.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// User-facing exception thrown when picking, reading, or saving transfer files.
class TransferFileException implements Exception {
  final String message;

  const TransferFileException(this.message);

  @override
  String toString() => message;
}

/// Content read from a user-selected import file.
class PickedTransferFile {
  final String name;
  final String content;

  const PickedTransferFile({
    required this.name,
    required this.content,
  });
}

/// Abstraction over platform SAF pick/save and share sheet IO (fakeable in tests).
abstract class TransferFileService {
  Future<PickedTransferFile?> pickImportFile();

  Future<void> shareExportFile({
    required String fileName,
    required String content,
    required String mimeType,
  });

  /// Saves the backup directly into `CornerCut/backups/` without prompting.
  /// Returns the human-readable saved path, or `null` on failure.
  Future<String?> saveExportFile({
    required String fileName,
    required String content,
    required String mimeType,
  });
}

/// Device implementation backed by `file_picker` (import), `share_plus`, and
/// Android's `MediaStore.Downloads` (`Downloads/CornerCut/backups/`) for
/// permission-free, prompt-free local backups.
class DeviceTransferFileService implements TransferFileService {
  static const MethodChannel _storageChannel =
      MethodChannel('com.manmit.cornercut/storage');

  const DeviceTransferFileService();

  @override
  Future<PickedTransferFile?> pickImportFile() async {
    // Use FileType.any because several Android SAF providers hide .txt/.json
    // exports under strict MIME filters; our parser validates content directly.
    final file = await FilePicker.pickFile(
      dialogTitle: 'Select solve backup',
      type: FileType.any,
    );
    if (file == null) {
      return null;
    }

    final size = await file.length();
    if (size != null && size > kMaxImportFileBytes) {
      final mb = (size / (1024 * 1024)).toStringAsFixed(1);
      throw TransferFileException(
        'File is too large ($mb MB). Maximum supported size is 50 MB.',
      );
    }

    final bytes = await file.readAsBytes();
    if (bytes.length > kMaxImportFileBytes) {
      throw const TransferFileException(
        'File is too large. Maximum supported size is 50 MB.',
      );
    }

    final decoded = stripUtf8Bom(utf8.decode(bytes, allowMalformed: true));
    return PickedTransferFile(name: file.name, content: decoded);
  }

  @override
  Future<void> shareExportFile({
    required String fileName,
    required String content,
    required String mimeType,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final target = File(p.join(tempDir.path, fileName));
    await target.writeAsString(content, encoding: utf8, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(target.path, mimeType: mimeType, name: fileName)],
        title: fileName,
      ),
    );
  }

  @override
  Future<String?> saveExportFile({
    required String fileName,
    required String content,
    required String mimeType,
  }) async {
    if (Platform.isAndroid) {
      final path = await _storageChannel.invokeMethod<String>(
        'saveToBackups',
        <String, dynamic>{
          'fileName': fileName,
          'content': content,
          'mimeType': mimeType,
        },
      );
      return path;
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(docsDir.path, 'CornerCut', 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    final target = File(p.join(backupDir.path, fileName));
    await target.writeAsString(content, encoding: utf8, flush: true);
    return target.path;
  }
}

final transferFileServiceProvider = Provider<TransferFileService>((ref) {
  return const DeviceTransferFileService();
});

/// Returns the MIME type matching an [ExportFormat].
String mimeTypeForExportFormat(ExportFormat format) {
  return switch (format) {
    ExportFormat.cornerCutJson => 'application/json',
    ExportFormat.csTimerJson => 'text/plain',
    ExportFormat.csv => 'text/csv',
  };
}
