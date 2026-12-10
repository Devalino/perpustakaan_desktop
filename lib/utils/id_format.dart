/// Menyusun ID dari nomor sequence, mis. formatId('B', 1) -> 'B001'.
String formatId(String prefix, int number, {int width = 3}) =>
    '$prefix${number.toString().padLeft(width, '0')}';
