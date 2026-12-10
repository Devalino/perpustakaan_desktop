/// Tarif denda: Rp1.000 per eksemplar buku per hari keterlambatan.
const int tarifDendaPerHari = 1000;

DateTime tanggalSaja(DateTime d) => DateTime(d.year, d.month, d.day);

/// Jumlah hari terlambat (0 bila tepat waktu atau lebih awal).
/// Hanya tanggal yang dibandingkan, jam diabaikan.
int hariTerlambat(DateTime jatuhTempo, DateTime tanggalKembali) {
  final jt = DateTime.utc(jatuhTempo.year, jatuhTempo.month, jatuhTempo.day);
  final k = DateTime.utc(
      tanggalKembali.year, tanggalKembali.month, tanggalKembali.day);
  final selisih = k.difference(jt).inDays;
  return selisih > 0 ? selisih : 0;
}

/// Denda = hari terlambat x total eksemplar x tarif per hari.
int hitungDenda({required int hariTerlambat, required int totalEksemplar}) =>
    hariTerlambat * totalEksemplar * tarifDendaPerHari;
