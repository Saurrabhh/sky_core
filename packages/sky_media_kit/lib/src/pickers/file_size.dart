extension type const FileSize(int bytes) {
  const FileSize.bytes(this.bytes);

  const FileSize.kb(int kb) : bytes = kb * _kb;

  const FileSize.mb(int mb) : bytes = mb * _mb;

  const FileSize.gb(int gb) : bytes = gb * _gb;
  static const int _kb = 1024;
  static const int _mb = _kb * 1024;
  static const int _gb = _mb * 1024;

  double get inKb => bytes / _kb;
  double get inMb => bytes / _mb;
  double get inGb => bytes / _gb;

  bool operator >(FileSize other) => bytes > other.bytes;
  bool operator <(FileSize other) => bytes < other.bytes;
  bool operator >=(FileSize other) => bytes >= other.bytes;
  bool operator <=(FileSize other) => bytes <= other.bytes;
}

/// Extension on [int] to create [FileSize] instances fluently.
extension FileSizeIntExtension on int {
  /// Returns a [FileSize] representing this number of bytes.
  FileSize get bytes => FileSize.bytes(this);

  /// Returns a [FileSize] representing this number of kilobytes.
  FileSize get kb => FileSize.kb(this);

  /// Returns a [FileSize] representing this number of megabytes.
  FileSize get mb => FileSize.mb(this);

  /// Returns a [FileSize] representing this number of gigabytes.
  FileSize get gb => FileSize.gb(this);
}
