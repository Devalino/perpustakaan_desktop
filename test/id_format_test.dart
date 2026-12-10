import 'package:flutter_test/flutter_test.dart';
import 'package:perpustakaan_desktop/utils/id_format.dart';

void main() {
  test('formatId mengisi nol di depan', () {
    expect(formatId('B', 1), 'B001');
    expect(formatId('A', 42), 'A042');
  });

  test('formatId tidak memotong angka di atas 999', () {
    expect(formatId('B', 1000), 'B1000');
  });
}
