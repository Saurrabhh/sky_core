extension type const FileSize._(int bytes) {
  const FileSize._checked(this.bytes)
    : assert(bytes >= 0, 'FileSize cannot be negative');

  const FileSize.bytes(int bytes) : this._checked(bytes);

  const FileSize.kb(int kb) : this._checked(kb * _kb);

  const FileSize.mb(int mb) : this._checked(mb * _mb);

  const FileSize.gb(int gb) : this._checked(gb * _gb);

  static const int _kb = 1024;
  static const int _mb = _kb * 1024;
  static const int _gb = _mb * 1024;

  double get inKb => bytes / _kb;

  double get inMb => bytes / _mb;

  double get inGb => bytes / _gb;

  bool operator <(FileSize other) => bytes < other.bytes;

  bool operator <=(FileSize other) => bytes <= other.bytes;

  bool operator >(FileSize other) => bytes > other.bytes;

  bool operator >=(FileSize other) => bytes >= other.bytes;

  FileSize operator +(FileSize other) => ._(bytes + other.bytes);

  int compareTo(FileSize other) => bytes.compareTo(other.bytes);
}
