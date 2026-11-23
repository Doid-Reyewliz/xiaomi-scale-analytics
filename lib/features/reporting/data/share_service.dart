import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/errors/app_exception.dart';

/// Handles OS file sharing via `share_plus` and local saving to an `exports`
/// directory.
class ShareService {
  ShareService({
    Future<ShareResult> Function(ShareParams)? shareHandler,
    Future<Directory> Function()? saveDirectoryProvider,
  }) : _shareHandler = shareHandler ?? SharePlus.instance.share,
       _saveDirectoryProvider =
           saveDirectoryProvider ?? getApplicationDocumentsDirectory;

  final Future<ShareResult> Function(ShareParams) _shareHandler;
  final Future<Directory> Function() _saveDirectoryProvider;

  /// Shares [file] using the OS share sheet.
  Future<void> shareFile(File file, {String? subject}) async {
    try {
      if (!await file.exists()) {
        throw ExportException('Cannot share missing file: ${file.path}');
      }
      await _shareHandler(
        ShareParams(
          files: <XFile>[XFile(file.path)],
          subject: subject,
        ),
      );
    } on ExportException {
      rethrow;
    } catch (e, st) {
      throw ExportException(
        'Failed to share file: ${file.path}',
        cause: e,
        stackTrace: st,
      );
    }
  }

  /// Copies [file] into an `exports` subdirectory of the save directory and
  /// returns the destination file path.
  Future<String?> saveToFiles(File file) async {
    try {
      if (!await file.exists()) {
        throw ExportException('Cannot save missing file: ${file.path}');
      }
      final baseDir = await _saveDirectoryProvider();
      final exportsDir = Directory(p.join(baseDir.path, 'exports'));
      await exportsDir.create(recursive: true);

      final destPath = p.join(exportsDir.path, p.basename(file.path));
      if (p.equals(p.canonicalize(file.path), p.canonicalize(destPath)) ||
          p.equals(file.path, destPath)) {
        return file.path;
      }
      final copied = await file.copy(destPath);
      return copied.path;
    } on ExportException {
      rethrow;
    } catch (e, st) {
      throw ExportException(
        'Failed to save file to exports directory: ${file.path}',
        cause: e,
        stackTrace: st,
      );
    }
  }
}
