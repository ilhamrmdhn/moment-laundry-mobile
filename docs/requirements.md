# Requirements Document - Aplikasi Manajemen Laundry (Android POS)

## 1. Deskripsi Sistem
Aplikasi Manajemen Laundry (**MOMent Laundry**) adalah sistem informasi *Point of Sale* (POS) dan manajemen operasional berbasis mobile khusus **Android** yang dirancang untuk mendigitalisasi operasional bisnis laundry outlet. Sistem ini memfasilitasi pencatatan pesanan *multi-service*, manajemen status pengerjaan cucian, cetak struk dan label identitas cucian via printer thermal Bluetooth, pengiriman nota kontekstual via WhatsApp, pencatatan keuangan arus kas operasional, ekspor laporan ke Excel, serta didukung keandalan antrean transaksi lokal (*offline queueing*).

---

## 2. Ruang Lingkup & Batasan Teknis (Technical Scope & Boundaries)
* **Target Platform:** Khusus **Android OS** (Smartphone & Tablet) dengan spesifikasi minimal **Android 5.0 (Lollipop / API 21)** hingga versi **Android 14+ (API 34/35)**.
* **Non-Target (Out of Scope):** **iOS (Apple iPhone/iPad)** dan distribusi **Apple App Store** tidak masuk dalam cakupan proyek karena *environment* pengembangan menggunakan Windows OS serta distribusi aplikasi ditujukan langsung ke perangkat outlet (*direct APK deployment*).
* **Metode Distribusi:** Berkas *Standalone Release Android Package* (`.apk`) yang diinstal langsung pada perangkat kasir/tablet milik mitra/toko.
* **Infrastruktur Backend:** *Cloud Backend-as-a-Service* (BaaS) menggunakan **Supabase Free Tier**:
  - Database: Relational PostgreSQL (alokasi 500 MB, penggunaan murni data teks & transaksi relasional).
  - Autentikasi: Supabase Auth (kapasitas hingga 50.000 pengguna aktif bulanan / MAU).
  - Kuota Transfer (Egress): 5 GB per bulan.
  - File Storage: **0 MB / Tidak Digunakan** (*Zero Cloud Storage*, tanpa biaya hosting file media).
  - Biaya Layanan Cloud: **Rp 0,- (*Zero Operational Cost*)**.
* **Integrasi Perangkat Keras (Hardware):** Printer Thermal Portable Bluetooth 58 mm (opsional 80 mm) berbasis protokol standar **ESC/POS**.
* **Integrasi Komunikasi Eksternal:** Aplikasi resmi **WhatsApp Android** melalui *Deep Link / Universal URI* (`whatsapp://send` / `https://wa.me/`) tanpa gateway API berbayar.
* **Arsitektur & State Management:** Flutter SDK dengan pola arsitektur **GetX** (*reactive state management*, *dependency injection*, dan *modular routing*).

---

## 3. Pengguna Sistem (Actors)
1. **Admin / Owner:** Memiliki hak akses penuh ke seluruh modul sistem: konfigurasi master data (layanan, metode pembayaran), pengaturan syarat & ketentuan nota, pemantauan omset harian, pencatatan pengeluaran operasional, serta analisis laporan keuangan & ekspor Excel.
2. **Kasir / Operator:** Bertugas melayani operasional harian outlet: input transaksi pelanggan, pemilihan paket cucian, pencetakan struk & label identitas pakaian, pembaruan status pengerjaan cucian, serta pengiriman nota dan pesan pengingat kepada pelanggan via WhatsApp.

---

## 4. Functional Requirements (Kebutuhan Fungsional)

### 4.1. Autentikasi, Otorisasi & Branding Terpusat
* **FR-01 (Login Akun Privat):** Form login menggunakan Email dan Kata Sandi dengan validasi ramah Bahasa Indonesia. Tidak menyediakan tombol daftar publik demi menjaga keamanan sistem privat kasir toko.
* **FR-01a (Ingat Saya):** Opsi *checkbox* "Ingat Saya" untuk menyimpan kredensial akun secara persisten di penyimpanan lokal perangkat (*SharedPreferences*).
* **FR-02 (Initial Admin Setup Wizard):** Ketika database dalam kondisi bersih/awal (0 user terdaftar), aplikasi secara otomatis mengarahkan ke form pendaftaran Admin (*RegisterView*) tanpa AppBar dan tanpa tautan login kembali. Menggunakan validasi ketat langsung tanpa ketergantungan OTP/SMTP eksternal:
  - **Nama Lengkap:** Wajib diisi, minimal 3 karakter, maksimal 40 karakter.
  - **Alamat Email:** Format email valid, maksimal 50 karakter, proteksi terhadap email kasir default.
  - **Password:** Minimal 6 karakter, maksimal 32 karakter, dengan toggle sembunyikan/tampilkan kata sandi.
  - Pendaftar pertama otomatis dibuat dan langsung diberi hak akses penuh `ADMIN`.
* **FR-02a (Proteksi Registrasi Publik):** Setelah akun Admin terbentuk, form pendaftaran langsung ditutup secara permanen untuk umum. Akses kasir baru hanya dapat dibuatkan oleh Admin dari dalam menu profil aplikasi.
* **FR-03 (Lupa Password):** Pengiriman instruksi pemulihan dan reset kata sandi ke email asli pemilik (Gmail).
* **FR-04 (Role-Based Access Control & Akun Kasir Internal):**
  - Menu **Laporan Keuangan**, **Metode Pembayaran**, **Manajemen Layanan**, dan **Pengaturan Catatan Nota** terproteksi khusus untuk role Admin.
  - **Akun Kasir Toko:** Dikelola terpusat oleh Admin menggunakan email internal (`AppConfig.defaultCashierEmail` / `kasir@momentlaundry.com`).
  - **Status-Aware Cashier Management:** Menu kelola akun mendeteksi keberadaan akun kasir di database secara reaktif. Jika akun kasir belum ada di database, sistem menampilkan badge `Belum Dibuat` (amber) dengan tombol dan formulir **"Buat Akun Kasir"**. Begitu akun berhasil dibuat, sistem otomatis bertransformasi menampilkan badge `Aktif` (hijau) dengan tombol **"Ganti Password Kasir"** via fungsi database `admin_ensure_cashier_account`.
  - Kasir memiliki akses fokus ke menu Beranda, Transaksi POS, Data Pelanggan, dan Koneksi Printer Thermal.
* **FR-04a (White-label & Centralized App Branding):** Identitas nama toko, alamat fisik outlet, aset logo, email kasir default, dan versi aplikasi terpusat di `AppConfig` serta terintegrasi dengan ikon launcher Android, *Native Launch Screen*, dan header struk cetak.

### 4.2. Manajemen Dashboard & Monitoring Operasional
* **FR-05 (Quick Stats Ringkasan Hari Ini):**
  - **Masuk Hari Ini:** Total akumulasi pesanan yang dibuat pada tanggal berjalan.
  - **Harus Selesai:** Total cucian yang dijadwalkan selesai hari ini (berdasarkan tenggat janji pengerjaan / `est_completed_at`).
  - **Lewat Waktu (Overdue):** Total cucian aktif yang telah melampaui janji selesai namun belum berstatus *Siap Ambil* atau *Selesai*.
* **FR-05a (Privasi Omset Persisten):** Kartu hero omset harian khusus Admin dilengkapi tombol mata (*toggle*) untuk menyembunyikan/menampilkan angka nominal pendapatan. Status sembunyi (*hide*) tersimpan persisten di penyimpanan lokal perangkat (*SharedPreferences*) sehingga tetap terjaga saat aplikasi ditutup atau dibuka kembali.
* **FR-05b (Antrean Cucian Aktif & Auto-Refresh):** Daftar ringkas pesanan aktif di beranda dengan navigasi instan ke detail transaksi. Statistik dan daftar antrean otomatis diperbarui (*auto-refresh*) secara reaktif setelah pembuatan transaksi baru atau saat berpindah antar tab navigasi.

### 4.3. Manajemen Data Master
* **FR-06 (Master Layanan Laundry):** Admin dapat menambah, mengubah, dan menonaktifkan paket layanan dengan atribut & validasi:
  - Nama Layanan (wajib diisi, maksimal **40 karakter** agar proporsional di cetak struk).
  - Satuan Pengerjaan: **Kiloan (Kg)**, **Satuan (Pcs)**, dan **Meteran (m)**.
  - Tarif harga per satuan (Rp, wajib diisi, numerik murni > 0, maksimal 9 digit / s.d. Rp 999.000.000).
  - Durasi / Estimasi Pengerjaan: Nilai angka (wajib diisi, numerik 1–999) + Pilihan Unit (**HARI** atau **JAM**).
  - Deskripsi/catatan pengerjaan (opsional, maksimal **150 karakter**).
* **FR-07 (Master Metode Pembayaran):** Admin dapat mengelola kanal pembayaran kasir:
  - Nama Metode (Tunai, QRIS, Transfer BCA/BRI/Mandiri, dsb.; wajib diisi, maksimal **30 karakter**).
  - Kategori: **Kas Fisik (CASH)** atau **Non-Tunai / Bank (NON_CASH)**.
  - Catatan / Nomor Rekening instruksi transfer (opsional, maksimal **100 karakter**).
  - Status aktif / nonaktif.

### 4.4. Manajemen Buku Pelanggan
* **FR-08 (Database Pelanggan):** Pencatatan nama pelanggan, nomor WhatsApp/telepon, dan alamat domisili.
* **FR-08a (Auto-Capitalize & Deteksi Duplikat Nomor):**
  - Sistem otomatis memformat huruf kapital pada setiap awal kata (*title case*) nama pelanggan.
  - Batas panjang nama pelanggan dibatasi maksimal **30 karakter** (`maxLength: 30`) agar saat dicetak besar ganda di struk thermal 58 mm tidak melebihi 2 baris (*anti-overflow* & hemat kertas).
  - Validasi nomor telepon khusus digit (`FilteringTextInputFormatter.digitsOnly`), batas panjang 9 s/d 15 digit (standar E.164), serta deteksi duplikat cerdas (awalan `08`, `628`, spasi, atau tanda hubung).
  - Alamat domisili dibatasi maksimal **150 karakter** untuk efisiensi penyimpanan database.
* **FR-09 (Pencarian Pelanggan Cepat):** Pencarian instan berdasarkan nama atau nomor handphone di form POS maupun daftar buku pelanggan.

### 4.5. Kasir POS & Siklus Transaksi
* **FR-10 (Keranjang Multi-Layanan):** Dalam satu transaksi nota, kasir dapat menggabungkan beberapa layanan sekaligus (misal: Cuci Komplit Kiloan + Bed Cover Satuan + Gorden Meteran).
* **FR-10a (Kuantitas Fleksibel & Satuan Dinamis):**
  - Layanan Kiloan mendukung input pecahan desimal dengan tombol penambah/pengurang cepat `+0.5 kg` / `-0.5 kg`.
  - Layanan Satuan & Meteran otomatis menggunakan bilangan bulat (*integer*) tanpa format desimal mengganggu (cth: `2 pcs`, bukan `2.0 pcs`).
* **FR-10b (Kalkulasi Otomatis Janji Selesai):** Estimasi waktu selesai (`est_completed_at`) dihitung otomatis oleh sistem berdasarkan durasi pengerjaan terlama dari layanan-layanan yang dipilih di keranjang.
* **FR-10c (Catatan Khusus Pesanan):** Input instruksi khusus per cucian (misal: "Noda saus di kerah", "Pemisahan bahan luntur") dibatasi maksimal **100 karakter** agar pesan nota WhatsApp ringkas dan tidak memboroskan kertas saat dicetak di struk thermal.
* **FR-10d (SOP Pembulatan Total Transaksi ke Kelipatan Rp 500 Terdekat):**
  - Kalkulasi total tagihan menggunakan formula `(subtotal / 500).round() * 500`.
  - Nominal selalu berakhir di kelipatan Rp 500 (contoh: 10.100 &rarr; 10.000, 10.400 &rarr; 10.500, 10.600 &rarr; 10.500, 10.800 &rarr; 11.000).
  - Menjamin kemudahan transaksi uang tunai di kasir tanpa membutuhkan koin receh Rp 100/200, serta selaras pada layar POS, struk thermal, dan nota WhatsApp.
* **FR-10e (Snapshot Tarif Satuan / Unit Price Persistence):**
  - Setiap rincian layanan transaksi merekam snapshot `unit_price` permanen pada tabel `transaction_items` saat transaksi dibuat.
  - Menjamin integritas data historis saat tarif master layanan diubah/dinaikkan di masa depan.
  - Menghilangkan kalkulasi balik `subtotal / quantity` sehingga tampilan harga per satuan pada Detail Nota, Struk Thermal Bluetooth, dan Nota WhatsApp selalu presisi dan bulat sesuai tarif riil (misal: `@Rp 7.000`).
* **FR-11 (Opsi Pembayaran Sadar Kasir):**
  - Pilihan status pembayaran: **LUNAS** atau **BELUM BAYAR**.
  - Pilihan metode pembayaran (Tunai, QRIS, Transfer Bank) default tidak terpilih (*uncheck*) agar kasir memilih secara sadar sesuai alat bayar riil pelanggan.
* **FR-12 (Siklus Status Pengerjaan Cucian & Proteksi Kasir):**
  - Alur status operasional: `ANTREAN` &rarr; `DIPROSES` &rarr; `SIAP AMBIL` &rarr; `SELESAI / DIAMBIL` (atau `BATAL`).
  - **Konfirmasi Pembatalan:** Pemilihan status `BATAL` diproteksi dialog konfirmasi untuk mencegah salah sentuh tidak sengaja di layar kasir.
  - **Proteksi Kas Belum Lunas:** Perubahan status ke `SELESAI` pada nota yang belum dibayar memicu dialog validasi agar pakaian tidak keluar sebelum dilunasi.
* **FR-12a (Filter, Pencarian & Pagination):**
  - Tab status transaksi: `Semua`, `Antrean`, `Diproses`, `Siap Ambil`, `Selesai`, `Batal`.
  - Pencarian fleksibel berdasarkan nomor nota invoice, nama pelanggan, atau nomor telepon.
  - Muatan bertahap (*pagination* 50 data) dan fitur *drag-to-dismiss keyboard*.
* **FR-12b (Smart Sorting):**
  - Tab operasional (`Antrean`, `Diproses`, `Harus Selesai`, `Lewat Waktu`) diurutkan otomatis berdasarkan **Janji Selesai Terdekat (Ascending)**.
  - Tab arsip riwayat (`Semua`, `Siap Ambil`, `Selesai`, `Batal`) diurutkan berdasarkan **Waktu Masuk Terbaru (Descending)**.
* **FR-12c (Always-Scrollable Pull-to-Refresh):** Daftar transaksi dan daftar pelanggan dapat ditarik untuk refresh (*pull-to-refresh*) pada seluruh kondisi, termasuk saat daftar masih kosong (0 item) maupun sedikit (1 item).

### 4.6. Sistem Pesan & Nota Digital WhatsApp
* **FR-13 (Nota Transaksi Baru via WA):** Mengirim rincian nota pesanan resmi via tautan langsung WhatsApp dengan ikon resmi WhatsApp (`AppIcons.whatsapp`):
  - Identitas outlet/brand toko.
  - Nomor invoice, tanggal masuk, estimasi janji selesai.
  - Rincian layanan dengan simbol perkalian bersih (`×`), total tagihan, dan status bayar.
  - **Catatan & Ketentuan Resmi:** 6 poin syarat & ketentuan standar operasional laundry.
* **FR-13a (Pengingat Cucian Siap Diambil):** Saat status pesanan mencapai `SIAP AMBIL`, tombol WhatsApp bertransformasi menjadi **"Pengingat WA"** untuk mengirim pesan penjemputan cucian yang ramah beserta instruksi lokasi dan status tagihan.
* **FR-13b (Auto-Hide saat Transaksi Selesai):** Saat pesanan mencapai status `SELESAI` (sudah diambil & dilunasi), tombol WhatsApp otomatis disembunyikan dari bilah aksi bawah agar operasional kasir tetap bersih, cepat, dan bebas dari keharusan mengirim chat penutup yang berlebihan (*overengineering*).
* **FR-13c (Menu Pesan Kontekstual Cepat):** Fitur tekan lama (*long-press*) pada tombol WhatsApp di detail nota yang memungkinkan kasir memilih antara mengirim pengingat siap ambil atau mengirim ulang nota transaksi awal.

### 4.7. Kustomisasi Syarat & Ketentuan Nota
* **FR-14 (Kustomisasi Poin Nota):** Admin dapat menyesuaikan poin-poin syarat nota (besaran batas klaim ganti rugi, batas waktu komplain, aturan pakaian luntur).
* **FR-14a (Live Chat Simulator Realtime):** Pratinjau interaktif bergaya gelembung obrolan WhatsApp yang menampilkan hasil pesan secara langsung saat teks diubah.
* **FR-14b (Tombol Reset Standar):** Fitur reset 1-klik untuk mengembalikan seluruh klausul catatan ke format standar resmi industri laundry.

### 4.8. Integrasi Cetak Struk Thermal Bluetooth
* **FR-15 (Koneksi Printer Bluetooth):**
  - Pemindaian (*scanning*) dan deteksi perangkat printer thermal Bluetooth yang terpasang (*paired devices*).
  - Penyimpanan MAC address printer terpilih di *SharedPreferences* dengan mekanisme auto-reconnect.
  - Dukungan pengaturan lebar kertas: **58 mm** atau **80 mm**.
  - **Animasi loading koneksi Bluetooth:** Indikator visual (*CircularProgressIndicator*) pada kartu status utama dan tombol daftar perangkat saat proses pairing/koneksi berlangsung, disertai proteksi *double-tap guard* untuk mencegah koneksi ganda.
  - **Konteks tombol navigasi cerdas:** Tombol navigasi "Atur Printer" pada snackbar peringatan disembunyikan secara otomatis jika pengguna sudah berada di halaman Pengaturan Printer.
* **FR-15a (Cetak Struk & Label Identitas Cucian):** Pencetakan 1 lembar struk thermal multifungsi (ESC/POS) yang berfungsi ganda sebagai bukti transaksi pelanggan sekaligus label identitas fisik pakaian:
  - **Header toko:** Nama outlet dicetak ekstra besar (*double size*), disertai alamat fisik outlet (bersumber dari `AppConfig.appAddress`) untuk identitas profesional dan navigasi pelanggan.
  - **Nama pelanggan:** Dicetak ekstra besar, tebal, dan proporsional ganda (*height & width: size2*) agar terbaca jelas dari kejauhan saat struk disematkan/ditempelkan pada pakaian/keranjang cucian.
  - **Tabel rincian layanan:** Kolom header dan isi terselaraskan presisi (`5|3|4`) agar judul Qty tegak lurus di atas angka kuantitas.
  - **Nama pelanggan panjang:** Sistem otomatis memecah per kata dan mencetak tiap baris dengan ukuran ganda tanpa terpotong tengah kata.
  - Rincian layanan, tarif historis per satuan, jumlah kuantitas, status pembayaran, catatan khusus pengerjaan, dan estimasi tanggal/jam selesai.
* **FR-15b (Uji Coba Cetak):** Pengujian koneksi printer langsung dari layar pengaturan melalui pencetakan struk sampel (*test print*).

### 4.9. Manajemen Keuangan & Ekspor Excel
* **FR-16 (Pencatatan Pengeluaran Harian):** Modul input biaya operasional toko dengan validasi ketat: keterangan belanja (wajib diisi, maksimal **100 karakter**), nominal rupiah (wajib numerik murni > 0, maksimal 9 digit), dan tanggal pengeluaran.
* **FR-17 (Laporan Arus Kas Multi-Periode):** Rekapitulasi Pemasukan, Pengeluaran, dan Laba Bersih berdasarkan filter: **Hari Ini**, **Bulan Ini**, **Semua**, dan **Rentang Tanggal Kustom**.
* **FR-18 (Ekspor Laporan ke Excel):** Ekspor berkas `.xlsx` terstruktur dan profesional yang terdiri dari 3 sheet:
  1. *Ringkasan Keuangan* (Laba Bersih & Komparasi Omset).
  2. *Rincian Pemasukan* (Daftar transaksi, nama pelanggan, layanan, metode pembayaran).
  3. *Rincian Pengeluaran* (Daftar pengeluaran operasional toko).
  Lengkap dengan *header navy*, format mata uang Rupiah, penataan lebar kolom proporsional, dan integrasi lembar bagikan sistem Android (*Android Share Sheet*).

---

## 5. Non-Functional Requirements (Kebutuhan Non-Fungsional)
* **NFR-01 (Performa & Kecepatan Respons):** Antarmuka beroperasi lancar (60 FPS) pada perangkat Android kelas *entry-level* hingga *mid-range*, serta waktu mulai aplikasi (*cold-start*) instan didukung *Android Native Launch Screen*.
* **NFR-02 (Keandalan Offline & Antrean Transaksi):**
  - Transaksi baru saat koneksi internet terputus disimpan ke antrean lokal (`OfflineSyncService`).
  - Pembaruan status cucian saat offline diantrekan secara aman.
  - Data master (layanan, metode pembayaran, pelanggan) di-*cache* di penyimpanan lokal perangkat untuk akses tanpa hambatan koneksi.
  - Sinkronisasi otomatis (*auto-sync*) ke database cloud Supabase saat jaringan internet kembali terhubung.
* **NFR-03 (Format Unik Invoice):**
  - Transaksi online: `INV-YYYYMMDD-001`
  - Transaksi offline: `INV-YYYYMMDD-OFF001` (dikonversi otomatis saat tersinkronisasi ke server).
* **NFR-04 (Izin Perangkat Android):** Pengelolaan izin secara transparan mengikuti regulasi Android modern:
  - Android 12 ke atas: Izin `BLUETOOTH_SCAN` dan `BLUETOOTH_CONNECT`.
  - Android 11 ke bawah: Izin `BLUETOOTH`, `BLUETOOTH_ADMIN`, dan `ACCESS_FINE_LOCATION`.
  - Akses internet: `INTERNET` dan `ACCESS_NETWORK_STATE`.
* **NFR-05 (Lokalisasi & Pengalaman Pengguna):** Seluruh antarmuka, format tanggal Indonesia (WIB), mata uang Rupiah (`Rp`), dan penanganan kesalahan teknis disajikan dalam Bahasa Indonesia yang ramah, sopan, dan jelas bagi pengguna awam.
