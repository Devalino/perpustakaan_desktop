# Perpustakaan Desktop

Aplikasi perpustakaan berbasis Flutter Desktop (Windows) dengan Oracle Database.
Tahap ini baru berisi fondasi: konfigurasi, koneksi, model, dan navigasi.

## Prasyarat
- Flutter SDK dengan dukungan Windows desktop (`flutter doctor` harus hijau untuk Windows).
- Oracle Database dan SQL Developer, sama seperti KopMa.

## Langkah pertama (sekali saja)
Folder ini hanya berisi `lib/`, `test/`, dan konfigurasi. Folder `windows/`
dibuat oleh Flutter:

```powershell
cd perpustakaan_desktop
flutter create --platforms=windows --project-name perpustakaan_desktop .
```

Lalu isi versi `oracledb` di `pubspec.yaml` (samakan dengan KopMa) dan jalankan:

```powershell
flutter pub get
flutter analyze
flutter test
```

## Menjalankan
```powershell
flutter run -d windows `
  --dart-define=DB_DSN=localhost:1521/FREEPDB1 `
  --dart-define=DB_USER=perpustakaan `
  --dart-define=DB_PASS=PASSWORD_DATABASE
```
Tanpa ketiga variabel tersebut, aplikasi menampilkan halaman peringatan.
Kredensial tidak disimpan di source code.

## Struktur
- `lib/config/` pembacaan `--dart-define` (`DatabaseConfig`).
- `lib/database/` `OracleConnection` (open/query/ping/close), interface `OracleDriver`, dan adapter `oracledb`.
- `lib/models/` model Dart sesuai PDM (6 tabel).
- `lib/screens/`, `lib/widgets/`, `lib/theme/` UI: sidebar, dashboard, placeholder.
- `lib/repositories/`, `lib/services/` disiapkan untuk tahap berikutnya.

## Status
- Adapter `lib/database/oracle_driver_adapter.dart` belum memanggil API `oracledb`; selama belum diisi, tombol **Uji koneksi** menampilkan pesan error yang menjelaskan hal itu.
- Koneksi ke Oracle belum diuji.
