import '../database/database_exception.dart';
import '../database/oracle_driver.dart';

/// Nomor baru dari NOMOR_DOK lewat fn_nomor_baru, di dalam transaksi [tx].
/// Ikut batal bila transaksi di-rollback, sehingga nomor tidak terbuang.
Future<String> nomorDariTx(DbSession tx, String jenis) async {
  final hasil = await tx.executeOutString(
    'BEGIN :hasil := fn_nomor_baru(:jenis); END;',
    {'jenis': jenis},
    'hasil',
  );
  if (hasil == null || hasil.isEmpty) {
    throw DatabaseException('Nomor $jenis tidak diperoleh dari database.');
  }
  return hasil;
}
