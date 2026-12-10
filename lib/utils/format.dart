String _dua(int n) => n.toString().padLeft(2, '0');

/// Format untuk dikirim ke Oracle: 2026-12-10.
String tanggalSql(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_dua(d.month)}-${_dua(d.day)}';

/// Format tampilan: 10/12/2026.
String tanggalTampil(DateTime d) => '${_dua(d.day)}/${_dua(d.month)}/${d.year}';

/// Rp1.000, Rp12.500, dst.
String rupiah(num n) {
  final digits = n.round().abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  final minus = n < 0 ? '-' : '';
  return '${minus}Rp$buf';
}
