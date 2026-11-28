# MOMent Laundry POS (`v1.0.0`)

Aplikasi kasir (*Point of Sale*) dan manajemen operasional laundry **offline-first** berbasis Flutter untuk gerai MOMent Laundry (`com.momentlaundry.pos`), terintegrasi dengan Supabase, printer thermal Bluetooth, notifikasi WhatsApp, dan rekapitulasi arus kas.

## Fitur Utama

- **POS Multi-Layanan:** Pencatatan pesanan `Kg`, `Pcs`, dan `Meter` dalam satu nota dengan kalkulasi subtotal dan pembulatan otomatis ke kelipatan Rp 500.
- **Offline-First & Auto-Sync:** Transaksi dan pembaruan status tetap berjalan saat offline menggunakan antrean lokal (`shared_preferences`), lalu tersinkronisasi otomatis ke Supabase saat koneksi kembali.
- **Pemantauan Alur Cucian:** Pelacakan status `Antrean` → `Diproses` → `Siap Ambil` → `Selesai` / `Batal`, lengkap dengan filter pesanan masuk hari ini, harus selesai hari ini, dan melewati estimasi.
- **Kontrol Akses (Owner & Kasir):** Pembatasan menu manajemen master/keuangan khusus Owner serta otorisasi **6 digit PIN Owner** (dengan *lockout* 30 detik setelah 5 kali salah) untuk pembatalan pesanan oleh kasir.
- **Printer Thermal & WhatsApp:** Pencetakan struk nota dan label pakaian ke printer Bluetooth 58mm / 80mm, serta pengiriman nota digital dan pengingat siap ambil via WhatsApp dengan teks ketentuan yang dapat disesuaikan.
- **Laporan Keuangan & Ekspor Excel:** Rekap pemasukan (Tunai / Non-Tunai), pengeluaran operasional, laba bersih harian/bulanan/kustom, dan ekspor ke berkas `.xlsx`.

## Teknologi

- **Framework:** Flutter (Dart SDK `^3.10.7`)
- **State & Routing:** `get: ^4.7.3`
- **Backend & Auth:** `supabase_flutter: ^2.18.3`
- **Penyimpanan Lokal & Offline:** `shared_preferences: ^2.5.5`, `crypto: ^3.0.3`
- **Hardware & Utilitas:** `print_bluetooth_thermal: ^1.2.1`, `esc_pos_utils_plus: ^2.0.4`, `excel: ^4.0.6`, `url_launcher: ^6.3.2`, `share_plus: ^13.3.1`, `permission_handler: 11.3.1`

## Struktur Proyek

```text
lib/        # Kode sumber aplikasi (bindings, controllers, core, models, routes, services, views)
test/       # Pengujian unit & widget (58 skenario uji)
docs/       # Dokumen PRD, UAT, spesifikasi kebutuhan, desain, dan skema database
assets/     # Ikon dan gambar antarmuka aplikasi
supabase_schema.sql
```

## Menjalankan, Menguji & Build

```bash
# 1. Instal dependensi
flutter pub get

# 2. Analisis statis & jalankan seluruh suite pengujian
flutter analyze
flutter test

# 3. Build APK release Android
flutter build apk --release
```

> **Catatan Build Release & Keamanan:** Skema database ada di [`supabase_schema.sql`](supabase_schema.sql). File penandatanganan rilis Android (`android/key.properties` dan keystore `*.jks`) dikecualikan melalui [`.gitignore`](.gitignore) — siapkan kedua file tersebut secara lokal sebelum menjalankan build release.

## Dokumentasi

- [`docs/PRD.md`](docs/PRD.md) & [`docs/PRD_Moment_Laundry_Final.docx`](docs/PRD_Moment_Laundry_Final.docx)
- [`docs/UAT_Moment_Laundry.md`](docs/UAT_Moment_Laundry.md) & [`docs/Dokumen_UAT_Moment_Laundry_v1.0.docx`](docs/Dokumen_UAT_Moment_Laundry_v1.0.docx)
- [`docs/requirements.md`](docs/requirements.md)
- [`docs/design.md`](docs/design.md)
- [`docs/database-schema.md`](docs/database-schema.md)
