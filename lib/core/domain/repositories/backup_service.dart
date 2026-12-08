import 'dart:io';

/// Atomic local JSON backup and restore contract.
abstract interface class BackupService {
  Future<File> exportJsonBackup({
    String? targetPath,
    bool includeScaleConfigs = true,
  });
  Future<void> restoreFromJsonBackup(File file);
}
