# Design Document - Aplikasi Manajemen Laundry (Mobile Flutter)

Dokumentasi arsitektur antarmuka (UI), pengalaman pengguna (UX), sistem desain, dan arsitektur teknis aplikasi **MOMent Laundry (LaundryPro POS)**.

---

## 1. Konsep Visual & Sistem Desain (Design System)

Aplikasi mengadopsi standar **Material Design 3** dengan estetika bersih, segar, modern, dan dirancang khusus untuk kenyamanan mata kasir saat digunakan seharian di layar *smartphone* maupun tablet.

### 1.1. Palet Warna (Color Palette - `AppColors`)
* **Primary (Biru Utama):** `#007AFF` / `#0284C7` &mdash; Melambangkan air, kebersihan, dan profesionalisme.
* **Primary Container:** `#E0F2FE` &mdash; Biru pastel lembut untuk latar belakang *badge* dan kartu aktif.
* **Secondary / WhatsApp (Hijau):** `#25D366` / `#16A34A` &mdash; Digunakan khusus untuk aksi WhatsApp, status Lunas, dan konfirmasi sukses.
* **Warning (Kuning / Amber):** `#F59E0B` &mdash; Indikator status *Antrean*, *Diproses*, dan pengingat cucian harus selesai.
* **Danger (Merah / Rose):** `#EF4444` &mdash; Indikator status *Lewat Waktu (Overdue)*, *Batal*, dan notifikasi gagal.
* **Surface & Background:** `#FFFFFF` (Surface kartu) dan `#F8FAFC` (Latar belakang aplikasi yang teduh).
* **Border & Divider:** `#E2E8F0` &mdash; Garis pemisah tipis dan rapi.

### 1.2. Tipografi & Hierarki Teks
* **Font Family:** `GoogleFonts.poppins` dan `GoogleFonts.inter` dengan kontras tinggi.
* **Display Titles:** `24px - 34px`, Weight 800 (Bold) untuk branding dan angka total tagihan.
* **Section Headers:** `16px - 18px`, Weight 700 (Bold).
* **Body / Subtitle:** `13px - 14px`, Weight 400 - 500 (Medium).
* **Caption & Meta:** `11px - 12px`, Weight 500 - 600 untuk waktu masuk, janji selesai, dan status badge.

### 1.3. Konfigurasi Branding Terpusat (`AppConfig`)
Sistem mengadopsi arsitektur *White-label*. Seluruh identitas aplikasi dikendalikan dari satu titik berkas:
👉 [`lib/core/constants/app_config.dart`](file:///d:/ALL%20PROJECT/laundry/lib/core/constants/app_config.dart)
* `appName`: `"MOMent Laundry"`
* `appAddress`: `"Jl. STT Telkom No.3, Sukapura\nDayeuhkolot - Bandung 40287"`
* `defaultCashierEmail`: `"kasir@momentlaundry.com"`
* `appIconAsset`: `"assets/icons/icon_app.png"`
* `appSplashAsset`: `"assets/icons/icon_splash.png"`
* `appVersion`: `"v1.0.0"`

---

## 2. Navigasi Utama & Struktur Aplikasi

Aplikasi menggunakan **`MainNavigationView`** dengan bilah navigasi bawah (*Bottom Navigation Bar*) yang memiliki 4 menu utama:

```mermaid
graph TD
    A[Native Launch Screen] --> B{Sesi Aktif?}
    B -- Sudah Login --> D[Main Navigation Bar]
    B -- Belum Login --> C1{Ada Admin di DB?}
    C1 -- Belum Ada --> C2[Setup Pemilik / Register]
    C1 -- Sudah Ada --> C3[Layar Login Privat]
    
    D --> E[1. Beranda / Dashboard]
    D --> F[2. Riwayat Transaksi]
    D --> G[3. Buku Pelanggan]
    D --> H[4. Profil & Pengaturan]
    
    E --> I[Buat Order POS Baru]
    F --> J[Detail Nota Transaksi]
    J --> K[Cetak Struk Thermal Bluetooth]
    J --> L[Kirim Nota / Pengingat WhatsApp]
    H --> M[Laporan Keuangan & Ekspor Excel]
    H --> N[Pengaturan Catatan & S&K Nota]
    H --> O[Pengaturan Printer Thermal]
    H --> P[Master Layanan & Metode Pembayaran]
```

---

## 3. Rincian Desain & Alur Setiap Layar

### 3.1. Layar Awal & Autentikasi
* **Native Launch Screen:** Menggunakan aset logo `icon_splash.png` yang ter-compile langsung ke sistem Android (Splash API 12+ dan layer-list pre-12) dengan latar putih bersih. Berjalan instan (~0.5 detik *cold-start*) tanpa delay buatan.
* **Layar Login (`LoginView`):**
  - Menampilkan logo `icon_app.png` berukuran besar (`92px` pada ponsel, `100px` pada tablet) langsung di atas latar belakang tanpa kotak container ekstra.
  - Form email dan kata sandi dengan ikon prefix dan tombol mata *show/hide password*.
  - Kotak centang (*checkbox*) "Ingat Saya" untuk menyimpan email dan kata sandi di *SharedPreferences*.
  - Notifikasi kegagalan login sepenuhnya diterjemahkan ke Bahasa Indonesia yang ramah (cth: *"Email atau kata sandi salah. Silakan periksa kembali."*).

### 3.2. Layar Beranda (`HomeView`)
* **Header App Bar:** Logo MOMent Laundry berdampingan dengan nama aplikasi dan tanggal hari ini berbahasa Indonesia (cth: `Minggu, 01 November 2026`).
* **Hero Card Omset Toko (Khusus Admin):** Kartu bergradasi elegan menampilkan total omset hari ini, dilengkapi ikon mata untuk menyembunyikan/menampilkan angka nominal.
* **Tombol Aksi Cepat:** Tombol hero biru menyala: **"Buat Order Laundry Baru"** untuk akses instan ke kasir POS.
* **Kartu Status Cucian Hari Ini (Operational Stats):**
  - **11 Masuk Hari Ini:** Total pesanan baru yang tercatat hari ini.
  - **4 Harus Selesai:** Total pesanan yang dijadwalkan tuntas hari ini.
  - **8 Lewat Waktu (Overdue):** Kartu beraksen *rose-red* yang menyorot pesanan terlambat agar segera diprioritaskan.
* **Cucian Aktif:** Daftar kartu transaksi antrean langsung di halaman depan.

### 3.3. Pembuatan Transaksi POS (`CreateOrderView`)
* **Pilih Pelanggan:** Kolom pencarian otomatis dengan tombol silang (*X*) yang langsung menurunkan keyboard virtual saat ditekan, serta tombol cepat "+ Pelanggan Baru".
* **Keranjang Multi-Layanan:** Kasir dapat menambahkan beberapa paket layanan sekaligus dalam satu pesanan.
  - **Kiloan:** Dilengkapi tombol penyesuaian cepat `+0.5 kg` / `-0.5 kg` serta input angka manual.
  - **Satuan & Meteran:** Format kuantitas bilangan bulat bersih tanpa desimal (`2 pcs`, `1 m`).
* **Kalkulasi Otomatis Janji Selesai:** Menghitung tanggal dan jam estimasi selesai secara otomatis berdasarkan durasi pengerjaan terlama dari layanan yang dipilih.
* **Catatan Khusus Pesanan:** Kotak teks opsional untuk menuliskan preferensi pelanggan.
* **Pilihan Pembayaran:** Status *LUNAS* / *BELUM BAYAR*, dengan pilihan metode bayar yang *uncheck* secara default.
* **Sticky Checkout Bar:** Bilah bawah tetap menampilkan total nominal tagihan dan tombol simpan transaksi yang mudah dijangkau jempol.

### 3.4. Riwayat Transaksi (`TransactionListView`)
* **Pencarian Cepat:** Pencarian nomor invoice, nama pelanggan, atau nomor telepon. Tombol *X* membersihkan teks sekaligus menutup keyboard secara otomatis.
* **Tab Status Pengerjaan (6 Tab):** `Semua`, `Antrean`, `Diproses`, `Siap Ambil`, `Selesai`, `Batal`.
* **Smart Sorting:**
  - Tab operasional (`Antrean`, `Diproses`, `Harus Selesai`, `Lewat Waktu`) diurutkan **Ascending** berdasarkan janji selesai terdekat.
  - Tab riwayat (`Semua`, `Siap Ambil`, `Selesai`, `Batal`) diurutkan **Descending** berdasarkan pesanan terbaru.
* **Always-Scrollable Pull-to-Refresh:** Seluruh tab (baik berisi 0 item, 1 item, maupun 50 item) selalu dapat ditarik ke bawah untuk refresh data berkat penerapan `AlwaysScrollableScrollPhysics` setinggi layar penuh.

### 3.5. Detail Nota Transaksi (`TransactionDetailView`)
* **Format Struk Digital:** Kartu putih berbingkai rapi yang menampilkan:
  - Header teks `MOMENT LAUNDRY` dengan alamat fisik outlet di bawahnya.
  - Nomor invoice dan tanggal masuk.
  - Badge Status Pembayaran & Badge Status Pengerjaan yang responsif (*anti-overflow*).
  - Rincian layanan dengan tanda perkalian bersih (`5.6 kg × Rp 8.000 • 1 Hari`).
  - Catatan khusus pelanggan.
  - Total Akhir tagihan yang menonjol.
* **Tombol Cetak Struk:** Menghubungkan ke printer thermal Bluetooth untuk mencetak struk kasir atau label tag cucian.
* **Tombol Dinamis WhatsApp:**
  - Saat pesanan baru / umum: Mengirim rincian nota lengkap beserta 6 poin syarat & ketentuan resmi.
  - Saat status `SIAP AMBIL`: Berubah menjadi **"Pengingat WA"** untuk mengirim pesan ramah bahwa cucian sudah wangi dan siap diambil di outlet.
  - Saat status `SELESAI`: Tombol WhatsApp otomatis disembunyikan, tombol **Cetak Struk** melebar penuh.
  - *Long-press* (tekan lama): Membuka dialog pilihan pesan jika kasir ingin mengirim ulang nota lengkap.

### 3.6. Pengaturan Catatan & Ketentuan Nota (`ReceiptSettingsView`)
* **Kartu Form Syarat & Ketentuan:** Area pengeditan teks aturan nota resmi.
* **Tombol `[ ↺ Reset Default ]`:** Didesain tegas dengan gaya *OutlinedButton* berlatar putih timbul dan garis tepi biru utama (bukan badge pasif) untuk memulihkan 6 poin standar laundry.
* **Live WhatsApp Chat Bubble Simulator:** Simulasi gelembung pesan hijau WhatsApp yang menampilkan hasil nota secara langsung saat teks diedit.

### 3.7. Manajemen Keuangan & Ekspor Excel (`ReportView`)
* **Filter Periode:** `Hari Ini`, `Bulan Ini`, `Semua`, dan `Kustom (Date Picker)`.
* **Kartu Arus Kas:** Total Pemasukan, Total Pengeluaran Operasional, dan Laba Bersih (*Net Profit*).
* **Catat Pengeluaran:** Modal bottom-sheet cepat untuk menginput pengeluaran harian.
* **Ekspor Excel:** Menghasilkan berkas `.xlsx` 3 sheet yang rapi, bergaris tipis, berheader navy profesional, dan dapat langsung dibagikan via WhatsApp atau disimpan ke penyimpanan perangkat.

---

## 4. Arsitektur Teknis & Dependensi

* **Framework:** Flutter 3.x (Dart 3.x).
* **State Management & Routing:** `GetX` (`GetxController`, `Obx`, `Get.snackbar`, `Get.toNamed`).
* **Backend Database & Auth:** Supabase (`supabase_flutter` 2.x) dengan PostgreSQL & Row Level Security (RLS).
* **Penyimpanan Lokal (Local Persistence & Offline Cache):** `shared_preferences` untuk token sesi, antrean transaksi offline, cache master data, dan preferensi printer.
* **Integrasi Printer Thermal:** `print_bluetooth_thermal` dan `esc_pos_utils_plus` untuk komunikasi Bluetooth dan formatting perintah byte ESC/POS.
* **Ekspor & Berbagi Dokumen:** `excel` (pembuatan spreadsheet multi-sheet) dan `share_plus` (native sharing intent).
* **Deep Link:** `url_launcher` untuk membuka aplikasi WhatsApp (`https://wa.me/`).
* **Generator Ikon & Splash:** `flutter_launcher_icons` dan `flutter_native_splash`.
