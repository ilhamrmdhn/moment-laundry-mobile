# Product Requirement Document (PRD)
# Sistem Informasi Kasir dan Manajemen Operasional Moment Laundry

## Informasi Dokumen
- Nama Produk: Sistem Kasir dan Manajemen Operasional Moment Laundry
- Target Pengguna: Pemilik dan Kasir Moment Laundry
- Platform: Android (smartphone dan tablet)
- Teknologi: Flutter, Supabase PostgreSQL, penyimpanan lokal SharedPreferences
- Format Rilis: Berkas APK mandiri

---

## 1. Latar Belakang dan Masalah

### 1.1 Profil Usaha
Moment Laundry adalah usaha jasa cuci pakaian yang telah beroperasi sejak tahun 2017 di Jalan STT Telkom No. 3, Sukapura, Dayeuhkolot, Kabupaten Bandung. Usaha ini berada di lingkungan tempat tinggal mahasiswa dengan perputaran cucian harian yang cukup ramai. Layanan yang disediakan meliputi cuci kiloan, satuan (seperti kemeja, jas, bed cover, dan selimut), serta meteran (seperti karpet dan gorden). Saat ini kegiatan operasional toko dijalankan oleh 4 orang karyawan.

### 1.2 Masalah yang Dihadapi
Berdasarkan wawancara dan pengamatan langsung di meja kasir Moment Laundry, ditemukan beberapa kendala operasional:
1. Catatan Masuk dan Keluar Masih Terpisah di Dua Buku:
   Penerimaan cucian dicatat di buku pakaian masuk, sedangkan pengambilan pakaian dicatat di buku pakaian keluar. Pemisahan catatan ini membuat kasir membutuhkan waktu lama saat mencari data nota dan kesulitan memeriksa status cucian ketika pelanggan menanyakannya.
2. Status Cucian Sulit Dipantau:
   Tahapan pengerjaan cucian (mulai dari antrean, cuci, kering, setrika, hingga siap ambil) hanya diingat oleh karyawan atau dilihat dari tumpukan pakaian di rak. Hal ini berisiko menyebabkan pakaian tertukar atau ada pesanan yang terlewat saat pesanan sedang banyak.
3. Pencatatan Keuangan Belum Terpusat:
   Pemasukan non-tunai hanya dipantau lewat aplikasi QRIS Merchant, uang tunai jarang dihitung secara teratur, dan belanja operasional toko (seperti detergen, parfum, plastik, dan listrik) belum dicatat secara khusus. Akibatnya, pemilik toko sulit mengetahui pemasukan bersih usaha secara pasti.
4. Jaringan Internet di Toko Kurang Stabil:
   Koneksi internet seluler di area ruko sering mengalami penurunan sinyal. Jika memakai sistem kasir berbasis web murni, kasir tidak bisa melayani transaksi saat jaringan internet terputus.
5. Pembatalan Transaksi Belum Ada Verifikasi:
   Kasir dapat membatalkan nota transaksi tanpa izin pemilik. Hal ini berisiko menimbulkan selisih kas, penghapusan pesanan sepihak, atau penyalahgunaan penerimaan uang di meja kasir.

### 1.3 Solusi yang Dibuat
Membangun aplikasi kasir Android khusus untuk Moment Laundry. Aplikasi ini menggabungkan pencatatan pesanan berbagai jenis layanan, pemantauan status pengerjaan cucian, pencetakan struk kasir sekaligus label tag pakaian menggunakan printer thermal Bluetooth, pengiriman nota otomatis lewat WhatsApp, pencatatan pengeluaran harian, serta rekap laporan keuangan ke berkas Excel. Aplikasi ini juga dilengkapi penyimpanan lokal agar kasir tetap bisa membuat nota saat internet sedang mati.

---

## 2. Tujuan dan Target Sistem

### 2.1 Tujuan Sistem
- Mempercepat proses kasir dalam melayani pesanan hingga cetak struk selesai dalam waktu kurang dari 45 detik.
- Mencegah risiko pakaian tertukar dengan mencetak struk thermal yang ditempelkan langsung pada kantong plastik cucian.
- Memberikan kemudahan bagi pelanggan untuk menerima rincian nota dan pengingat pengambilan cucian lewat WhatsApp.
- Membantu pemilik toko melihat total uang masuk keseluruhan, rincian kas tunai dan non-tunai, biaya pengeluaran, serta laba bersih secara otomatis.
- Menjamin operasional kasir tetap berjalan normal saat koneksi internet mati.
- Memastikan sistem tidak memerlukan biaya langganan bulanan bagi mitra.

### 2.2 Target Keberhasilan
- Tidak ada data nota yang hilang saat terjadi perpindahan antara kondisi online dan offline.
- Nomor nota yang dibuat saat offline (INV-YYYYMMDD-OFFxxxxx) dapat tersinkronisasi ke server tanpa ada nomor yang bentrok.
- Data nota pesanan dan rincian item layanan selalu tersimpan utuh bersamaan di database.
- Laporan keuangan dapat diunduh ke format Excel langsung dari perangkat kasir dalam waktu hitungan detik.

---

## 3. Batasan Sistem

### 3.1 Ruang Lingkup Fitur
- Login akun untuk pemilik toko dan kasir.
- Pengaturan master data layanan laundry (kiloan, satuan, meteran).
- Pengelolaan buku data pelanggan beserta nomor teleponnya.
- Pencatatan transaksi kasir dengan beberapa layanan sekaligus dalam satu nota.
- Perhitungan total bayar otomatis dengan aturan pembulatan kas ke kelipatan Rp 500 terdekat.
- Pengelolaan tahapan status cucian (Antrean, Diproses, Siap Ambil, Selesai, Batal).
- Cetak struk ke printer thermal Bluetooth ukuran 58mm.
- Pengiriman nota dan pesan pengingat ambil cucian lewat WhatsApp.
- Pencatatan pengeluaran belanja harian toko.
- Laporan arus kas dan ekspor data ke berkas Microsoft Excel.
- Penyimpanan data transaksi di HP saat internet mati dan sinkronisasi otomatis ke server saat internet aktif kembali.

### 3.2 Batasan di Luar Sistem
- Sistem tidak menggantikan timbangan digital yang ada di gerai. Kasir tetap menimbang pakaian di timbangan digital milik toko, lalu mengetikkan angka beratnya ke dalam aplikasi.
- Sistem tidak terhubung langsung ke sistem perbankan otomatis. Verifikasi pembayaran QRIS dilakukan secara manual oleh kasir lewat aplikasi QRIS Merchant atau bukti pembayaran pelanggan.
- Sistem tidak menyediakan aplikasi untuk pelanggan umum. Komunikasi ke pelanggan hanya menggunakan pesan WhatsApp dan struk fisik.
- Database server tidak menyimpan berkas foto pakaian agar kapasitas penyimpanan cloud tetap hemat dan bebas biaya.

### 3.3 Kebutuhan Perangkat dan Infrastruktur
- Aplikasi berjalan pada smartphone atau tablet dengan sistem operasi Android (minimal Android 5.0 Lollipop).
- Menggunakan printer thermal portabel Bluetooth 58mm dengan kertas roll ukuran 57x40mm.
- Database menggunakan layanan gratis Supabase PostgreSQL.

---

## 4. Hak Akses Pengguna

Sistem membedakan hak akses menjadi dua peran pengguna:

### 4.1 Pemilik (Admin)
Pemilik memegang kendali penuh atas data dan laporan toko:
- Mengatur data layanan, harga tarif, dan estimasi waktu selesai cucian.
- Mengatur akun dan password untuk kasir.
- Mengatur klausul syarat dan ketentuan nota yang dikirim ke WhatsApp pelanggan.
- Melihat total omset harian toko, dilengkapi tombol privasi untuk menyembunyikan nominal di layar.
- Mencatat pos pengeluaran belanja toko (seperti detergen, parfum, plastik, dan listrik).
- Melihat ringkasan arus kas dan mengunduh laporan keuangan ke format Excel.
- Memasukkan PIN rahasia untuk menyetujui pembatalan pesanan yang diajukan oleh kasir.

### 4.2 Kasir (Operator)
Karyawan meja depan yang bertugas melayani pelanggan secara langsung:
- Mendaftarkan pelanggan baru dan mencari pelanggan lama.
- Membuat pesanan laundry baru untuk pelanggan.
- Menerima pembayaran uang tunai atau QRIS, lalu mencetak struk kasir.
- Mengirimkan rincian nota dan pesan pengingat cucian siap ambil ke WhatsApp pelanggan.
- Mengubah status pengerjaan cucian sesuai tahapan pengerjaan di gerai.
- Mengajukan pembatalan nota pesanan yang keliru dengan persetujuan PIN 6 digit Pemilik.
- Menyambungkan perangkat kasir ke printer thermal Bluetooth.

### 4.3 Matriks Pembagian Hak Akses
| Fitur dan Menu | Pemilik (Admin) | Kasir (Operator) | Keterangan Keamanan |
| :--- | :--- | :--- | :--- |
| Login Akun Sistem | Ya | Ya | Masuk menggunakan email dan password |
| Buat Pesanan Baru | Ya | Ya | Menu utama transaksi di meja depan |
| Kelola Data Pelanggan | Ya | Ya | Tambah, ubah, dan cari nomor pelanggan |
| Ubah Status Cucian | Ya | Ya | Antrean, Diproses, Siap Ambil, Selesai |
| Batalkan Pesanan Belum Bayar | Ya | Butuh PIN Pemilik | Untuk role Kasir wajib memasukkan 6 digit PIN Pemilik |
| Batalkan Pesanan Sudah Lunas | Ya | Butuh PIN Pemilik | Untuk role Kasir wajib memasukkan 6 digit PIN Pemilik |
| Lihat Widget Omset Toko | Ya | Disembunyikan | Layar kasir tidak menampilkan total omset |
| Kelola Layanan dan Harga | Ya | Tidak | Hanya bisa diakses oleh akun Pemilik |
| Kelola Akun Karyawan Kasir | Ya | Tidak | Pemilik membuat akun kasir dari aplikasi |
| Input Biaya Pengeluaran | Ya | Tidak | Pencatatan belanja toko khusus Pemilik |
| Laporan Kas dan Ekspor Excel | Ya | Tidak | Menu laporan disembunyikan dari kasir |
| Hubungkan Printer Bluetooth | Ya | Ya | Mencari dan menyambungkan printer thermal kasir |
| Kustomisasi Ketentuan Nota | Ya | Tidak | Mengatur 6 klausul syarat dan ketentuan nota |

---

## 5. Kebutuhan Fungsional

### 5.1 Modul Akun dan Keamanan
- FR-01: Aplikasi menyediakan halaman login menggunakan alamat email dan kata sandi. Halaman pendaftaran publik sengaja ditiadakan demi keamanan internal toko.
- FR-02: Aplikasi secara otomatis menyimpan email terakhir yang berhasil masuk pada memori perangkat, sehingga kasir tidak perlu mengetik ulang email saat membuka aplikasi kembali.
- FR-03: Saat database masih kosong saat pertama kali dipasang, aplikasi otomatis membuka formulir pembuatan akun Pemilik pertama, lalu mengunci akses pendaftaran setelahnya.
- FR-04: Reset kata sandi Pemilik dilakukan melalui pengiriman tautan ke email asli pemilik. Sistem memastikan email yang dimasukkan benar-benar milik akun Pemilik sebelum mengirim tautan, dilengkapi jeda waktu tunggu 60 detik agar tidak terjadi pengiriman email berulang.
- FR-05: Pemilik dapat membuat atau mengganti kata sandi akun kasir langsung dari menu profil aplikasi.

### 5.2 Modul Data Layanan dan Pelanggan
- FR-06: Pemilik dapat menambah, mengubah tarif atau rincian, dan menghapus paket layanan laundry.
- FR-07: Layanan mendukung 3 satuan hitung: Kiloan (Kg), Satuan (Pcs), dan Meteran (m), serta satuan waktu pengerjaan: Hari atau Jam.
- FR-08: Sistem mencatat data pelanggan berupa nama lengkap, nomor WhatsApp, dan alamat atau nama kos pelanggan.
- FR-09: Formulir pelanggan memeriksa nomor kembar untuk mencegah data ganda. Nomor telepon disimpan ke database dalam format standar 628xx untuk integrasi WhatsApp, namun ditampilkan pada antarmuka aplikasi dalam format lokal (08xx-xxxx-xxxx) agar mudah dibaca kasir.

### 5.3 Modul Transaksi Kasir
- FR-10: Kasir dapat mencari pelanggan yang sudah terdaftar atau langsung menambah pelanggan baru di halaman kasir tanpa harus berpindah menu.
- FR-11: Keranjang transaksi kasir bisa menampung beberapa jenis layanan sekaligus dalam satu nota (misalnya cuci komplit kiloan digabung dengan bed cover satuan).
- FR-12: Input berat kiloan menerima angka desimal dengan tombol cepat kelipatan 0.5 kg, sedangkan layanan satuan dan meteran dikunci pada bilangan bulat.
- FR-13: Berat kiloan yang dimasukkan kasir mengacu pada angka yang tertera di timbangan digital toko.
- FR-14: Total harga pesanan otomatis dibulatkan ke kelipatan Rp 500 terdekat menggunakan rumus pembulatan kasir. Tagihan nota selalu berakhiran Rp 000 atau Rp 500 agar kasir tidak kesulitan mencari uang kembalian koin kecil.
- FR-15: Sistem mengunci harga satuan layanan pada saat transaksi dibuat, sehingga perubahan harga di masa depan tidak mengubah nominal pada nota lama.
- FR-16: Sistem menghitung tanggal dan jam estimasi cucian selesai secara otomatis berdasarkan durasi paling lama dari layanan yang dipilih di keranjang.
- FR-17: Pilihan metode pembayaran dimuat secara dinamis dari master data payment_methods (seperti Tunai dan QRIS). Pilihan berada dalam posisi kosong saat status dipilih Lunas, sehingga kasir wajib memilih cara bayar secara teliti.
- FR-18: Layar kasir dilindungi pengaman tombol kembali. Jika formulir kasir sudah terisi pakaian, menekan tombol kembali fisik di HP akan memunculkan konfirmasi agar ketikan kasir tidak hilang secara tidak sengaja.

### 5.4 Modul Status Cucian dan Pencegahan Selisih Kas
- FR-19: Sistem mengelola tahapan status pengerjaan cucian secara berurutan:
  - ANTREAN: Cucian baru diterima dan diletakkan di rak antrean.
  - DIPROSES: Cucian sedang dicuci, dikeringkan, atau disetrika.
  - SIAP AMBIL: Cucian sudah selesai disetrika, dibungkus rapi, dan siap diambil.
  - SELESAI: Cucian sudah diambil oleh pelanggan dan pembayaran lunas.
  - BATAL: Pesanan dibatalkan secara sah.
- FR-20: Jika kasir mengubah pesanan yang belum lunas menjadi Selesai, aplikasi memunculkan peringatan agar kasir memastikan uang pembayaran sudah diterima sebelum pakaian diserahkan ke pelanggan.
- FR-21: Setiap pembatalan pesanan oleh akun Kasir (baik yang berstatus Belum Bayar maupun Lunas) wajib memasukkan 6 digit PIN otorisasi Pemilik, dilengkapi pesan galat kontekstual (PIN belum diatur, perlu koneksi internet, atau PIN salah) serta jeda pengamanan 30 detik setelah 5 kali percobaan PIN salah. Akun Pemilik dapat langsung membatalkan pesanan melalui dialog konfirmasi tanpa input PIN.
- FR-22: Daftar antrean cucian aktif diurutkan berdasarkan janji selesai yang paling dekat, lengkap dengan tanda pengingat merah jika cucian sudah melewati tenggat waktu.

### 5.5 Modul Cetak Struk Printer Thermal Bluetooth
- FR-23: Aplikasi dapat mencari, menghubungkan, dan menyimpan alamat Bluetooth printer kasir secara otomatis.
- FR-24: Format struk thermal 58mm dirancang berfungsi ganda sebagai nota pembayaran sekaligus label identitas pakaian:
  - Bagian atas memuat nama Moment Laundry dan alamat lengkap gerai.
  - Nama pelanggan dicetak dengan ukuran huruf dua kali lebih tinggi agar terbaca jelas saat struk disematkan di kantong pakaian di rak antrean.
  - Nomor nota dicetak tebal sebagai kode utama pencarian.
  - Rincian layanan dicetak rapi 3 kolom (nama paket, jumlah, dan subtotal).
  - Bagian bawah memuat tanggal estimasi selesai dan ucapan terima kasih.

### 5.6 Modul Nota WhatsApp dan Pengingat Ambil
- FR-25: Tersedia tombol kirim nota WhatsApp yang langsung membuka aplikasi WhatsApp di HP kasir dengan draf pesan otomatis tanpa memakai layanan pihak ketiga berbayar.
- FR-26: Pesan nota memuat nomor nota, rincian cucian, total biaya, estimasi waktu selesai, dan 6 poin syarat ketentuan resmi toko.
- FR-27: Saat status cucian diubah menjadi Siap Ambil, tombol WhatsApp otomatis berganti fungsi menjadi tombol pengingat pengambilan agar kasir dapat langsung mengabari pelanggan bahwa cucian sudah siap diambil.
- FR-28: Pemilik toko dapat mengubah isi syarat dan ketentuan nota langsung dari aplikasi dengan tampilan simulasi pesan WhatsApp secara langsung.

### 5.7 Modul Laporan Keuangan dan Ekspor Excel
- FR-29: Pemilik dapat mencatat pengeluaran harian toko yang mencakup keterangan keperluan belanja, nominal uang, dan tanggal pengeluaran.
- FR-30: Ringkasan arus kas menyajikan total pemasukan keseluruhan, rincian uang masuk tunai, rincian uang masuk non-tunai, total pengeluaran belanja toko, dan laba bersih riil.
- FR-31: Filter laporan keuangan menyediakan pilihan rentang waktu: Hari Ini, Bulan Ini, dan Rentang Tanggal Bebas (maksimal 31 hari per penarikan data agar memori HP kasir tetap ringan).
- FR-32: Aplikasi dapat mengunduh laporan keuangan ke berkas Microsoft Excel (.xlsx) dengan 3 lembar kerja terstruktur:
  - Lembar 1: Ringkasan Laba Rugi dan Komparasi Kas Tunai vs Non-Tunai.
  - Lembar 2: Rincian Pemasukan Kasir (seluruh pesanan yang lunas).
  - Lembar 3: Rincian Pengeluaran Toko.
  Berkas Excel yang dihasilkan dapat langsung dikirimkan lewat WhatsApp atau disimpan ke Google Drive.

---

## 6. Kebutuhan Non-Fungsional

### 6.1 Keandalan Saat Tanpa Internet
- NFR-01: Aplikasi memeriksa status jaringan internet secara berkala dengan batas waktu tunggu cepat (1.5 detik).
- NFR-02: Jika kasir membuat pesanan saat internet mati, transaksi langsung tersimpan di penyimpanan lokal HP kasir dengan nomor nota berformat `INV-YYYYMMDD-OFFxxxxx`.
- NFR-03: Aplikasi menjalankan sinkronisasi latar belakang otomatis setiap 20 detik dan saat aplikasi kembali dibuka. Begitu internet aktif kembali, seluruh antrean nota offline langsung terunggah ke database server tanpa perlu ditekan tombol manual.
- NFR-04: Pemisahan format penomoran antara transaksi online (INV-YYYYMMDD-XXX) dan transaksi offline (INV-YYYYMMDD-OFFxxxxx) menjamin nomor nota tidak bentrok saat proses sinkronisasi ke server.

### 6.2 Keutuhan Transaksi Data
- NFR-05: Penyimpanan pesanan ke database cloud dijalankan lewat satu perintah transaksi utuh. Data induk nota dan seluruh baris rincian baju disimpan bersamaan. Jika koneksi terputus di tengah proses, server otomatis membatalkan perubahan sehingga tidak ada nota kosong tanpa rincian baju yang tertinggal di server.

### 6.3 Keamanan dan Proteksi Data
- NFR-06: Database menerapkan aturan keamanan Row Level Security pada PostgreSQL. Akun kasir hanya diizinkan membaca profilnya sendiri dan diblokir dari membaca data PIN milik Pemilik.
- NFR-07: PIN Pemilik 6 digit disimpan dalam bentuk kode acak terenkripsi (hash SHA-256) pada database dan memori HP.
- NFR-08: Seluruh fungsi penting di database (seperti pembuatan akun kasir dan ganti PIN) mencabut izin akses dari pengguna umum dan memastikan hanya akun Pemilik yang dapat menjalankannya.

### 6.4 Tampilan dan Kemudahan Pemakaian
- NFR-09: Tampilan aplikasi berjalan ringan dan lancar pada smartphone Android kelas pemula dengan memori RAM 2 GB.
- NFR-10: Seluruh teks tombol, penamaan hari/bulan, format rupiah, dan pesan peringatan menggunakan Bahasa Indonesia yang sederhana dan mudah dipahami karyawan toko.

---

## 7. Struktur Basis Data

Aplikasi menggunakan 7 tabel utama di database PostgreSQL Supabase:

### 7.1 Relasi Antar Tabel

```mermaid
classDiagram
    direction LR
    customers "1" --> "N" transactions
    users "1" --> "N" transactions
    users "1" --> "N" expenses
    payment_methods "1" --> "N" transactions
    transactions "1" --> "N" transaction_items
    services "1" --> "N" transaction_items
```

Keterangan Relasi:
- users ke transactions: Satu user (kasir atau pemilik) dapat mencatat banyak transaksi (1 : N).
- users ke expenses: Satu user dapat mencatat banyak pengeluaran operasional (1 : N).
- customers ke transactions: Satu pelanggan dapat memiliki banyak riwayat transaksi nota (1 : N).
- transactions ke transaction_items: Satu nota transaksi memuat satu atau banyak rincian item cucian (1 : N).
- services ke transaction_items: Satu paket layanan dapat dirujuk di banyak rincian pesanan (1 : N).
- payment_methods ke transactions: Satu metode pembayaran dapat digunakan pada banyak transaksi (1 : N).

### 7.2 Kamus Data Struktur Tabel

#### 1. Tabel users (Akun Pengguna)
- id (UUID, Primary Key): ID pengguna yang terhubung dengan sistem login Supabase.
- full_name (Text): Nama lengkap kasir atau pemilik toko.
- role (Text): Peran akses akun, bernilai 'ADMIN' atau 'KASIR'.
- owner_pin (Text, Boleh Kosong): Kode enkripsi SHA-256 dari 6 digit PIN otorisasi Pemilik.
- created_at (Timestamptz): Waktu akun dibuat.

#### 2. Tabel customers (Buku Pelanggan)
- id (UUID, Primary Key): ID unik pelanggan.
- name (Text): Nama pelanggan (maksimal 30 huruf agar rapi di struk).
- phone (Text): Nomor WhatsApp pelanggan yang sudah dirapikan ke format standar 628xx.
- address (Text, Boleh Kosong): Catatan alamat atau nama kos tempat tinggal pelanggan.
- created_at (Timestamptz): Waktu pelanggan didaftarkan.

#### 3. Tabel services (Daftar Layanan Laundry)
- id (UUID, Primary Key): ID unik layanan.
- name (Text): Nama paket (contoh: Cuci Komplit Reguler, Bed Cover Sedang, Gorden).
- unit_type (Text): Satuan hitung, bernilai 'KILOAN', 'SATUAN', atau 'METER'.
- price (Numeric): Tarif harga per satuan dalam rupiah.
- duration (Integer): Angka durasi waktu pengerjaan.
- duration_unit (Text): Satuan durasi pengerjaan, bernilai 'HARI' atau 'JAM'.
- description (Text, Boleh Kosong): Keterangan atau deskripsi rincian layanan.
- created_at (Timestamptz): Waktu paket layanan didaftarkan.

#### 4. Tabel transactions (Induk Nota Pesanan)
- id (UUID, Primary Key): ID transaksi.
- invoice_number (Text, Unik): Nomor nota berformat `INV-YYYYMMDD-XXX` (online) atau `INV-YYYYMMDD-OFFxxxxx` (offline).
- user_id (UUID, Relasi ke users): ID kasir yang memproses pesanan.
- customer_id (UUID, Relasi ke customers): ID pelanggan pemilik cucian.
- total_amount (Numeric): Total tagihan setelah pembulatan ke kelipatan Rp 500 terdekat.
- payment_status (Text): Status pembayaran, bernilai 'LUNAS' atau 'BELUM'.
- payment_method (Text, Boleh Kosong): Cara bayar, bernilai 'Tunai', 'QRIS', atau 'Transfer'.
- paid_at (Timestamptz, Boleh Kosong): Waktu uang pembayaran diterima kasir.
- order_status (Text): Status cucian, bernilai 'ANTREAN', 'DIPROSES', 'SIAP AMBIL', 'SELESAI', atau 'BATAL'.
- est_completed_at (Timestamptz): Estimasi waktu janji cucian selesai.
- notes (Text, Boleh Kosong): Catatan khusus cucian (contoh: jangan disetrika panas).
- created_at (Timestamptz): Waktu nota pesanan dibuat.

#### 5. Tabel transaction_items (Rincian Item per Nota)
- id (UUID, Primary Key): ID unik baris cucian.
- transaction_id (UUID, Relasi ke transactions): ID nota induk transaksi.
- service_id (UUID, Relasi ke services): ID paket layanan yang dipilih.
- unit_price (Numeric): Harga satuan layanan saat nota dicetak.
- quantity (Numeric): Jumlah cucian (desimal untuk kiloan, angka bulat untuk satuan/meteran).
- subtotal (Numeric): Total harga sebelum pembulatan nota.

#### 6. Tabel expenses (Catatan Pengeluaran Toko)
- id (UUID, Primary Key): ID unik pengeluaran.
- user_id (UUID, Relasi ke users): ID pembuat catatan belanja.
- description (Text): Keterangan rincian keperluan pengeluaran belanja.
- amount (Numeric): Nominal uang yang dikeluarkan.
- expense_date (Date): Tanggal pengeluaran belanja dilakukan.
- created_at (Timestamptz): Waktu pencatatan di dalam sistem.

#### 7. Tabel payment_methods (Master Metode Pembayaran)
- id (UUID, Primary Key): ID unik metode pembayaran.
- name (Text): Nama cara bayar (contoh: 'Tunai', 'QRIS', 'Transfer').
- category (Text): Kategori kas, bernilai 'CASH' (uang tunai) atau 'NON_CASH' (non-tunai).
- description (Text, Boleh Kosong): Keterangan singkat metode pembayaran.
- is_active (Boolean): Status aktif metode untuk ditampilkan pada opsi kasir POS.
- created_at (Timestamptz): Waktu pembuatan master data.

---

## 8. Alur Penggunaan Utama

### 8.1 Alur Transaksi Kasir POS (Pencatatan Pesanan Baru)

```mermaid
flowchart TD
    A(["Mulai"]) --> B[/"Buka Menu 'Buat Order Laundry'"/]
    B --> C[/"Pilih Pelanggan & Masukkan Item Layanan"/]
    C --> D["Hitung Subtotal & Pembulatan Otomatis (Kelipatan Rp 500)"]
    D --> E{"Status Bayar Lunas?"}
    E -- "Ya" --> F[/"Pilih Metode Bayar: Tunai / QRIS"/]
    E -- "Tidak" --> G["Kosongkan Metode Bayar (Belum Lunas)"]
    F --> H[/"Tekan Tombol 'Simpan Transaksi'"/]
    G --> H
    H --> I{"Koneksi Internet Aktif?"}
    I -- "Ya (Online)" --> J["Kirim ke Server Supabase (INV-YYYYMMDD-XXX)"]
    I -- "Tidak (Offline)" --> K["Simpan di Memori HP Lokal (INV-YYYYMMDD-OFFxxxxx)"]
    J --> L[/"Cetak Struk Thermal & Kirim Nota WhatsApp"/]
    K --> L
    L --> M(["Selesai"])
```

1. Kasir membuka menu **Buat Order Laundry** melalui tombol beranda atau bilah navigasi utama aplikasi.
2. Kasir memilih data pelanggan yang sudah terdaftar atau menekan tombol Tambah untuk mendaftarkan pelanggan baru.
3. Kasir memilih paket layanan (kiloan, satuan, atau meteran) dan memasukkan kuantitas atau berat cucian dari timbangan digital.
4. Aplikasi menghitung subtotal dan otomatis membulatkan total tagihan akhir ke kelipatan Rp 500 terdekat.
5. Kasir menentukan status pembayaran: jika Lunas wajib memilih metode pembayaran Tunai atau QRIS, jika Belum maka metode pembayaran dikosongkan.
6. Kasir menekan tombol **Simpan Transaksi**.
7. Sistem memverifikasi koneksi internet: jika online data langsung tersimpan ke server Supabase (`INV-YYYYMMDD-XXX`), jika offline data tersimpan di penyimpanan lokal HP (`INV-YYYYMMDD-OFFxxxxx`).
8. Jendela ringkasan sukses muncul di layar; kasir dapat langsung mencetak struk thermal 58mm ke printer Bluetooth atau mengirim nota digital ke WhatsApp pelanggan.

### 8.2 Alur Pembaruan Status Cucian dan Pengingat Ambil

```mermaid
flowchart TD
    A(["Mulai"]) --> B[/"Buka Menu 'Status Cucian'"/]
    B --> C[/"Tampilkan Daftar Antrean Aktif (Urutan Janji Terdekat)"/]
    C --> D[/"Ubah Status Menjadi 'SIAP AMBIL'"/]
    D --> E[/"Kirim Chat WhatsApp Pengingat Ambil ke Pelanggan"/]
    E --> F["Pelanggan Datang ke Gerai Mengambil Pakaian Bersih"]
    F --> G{"Status Pembayaran Sudah Lunas?"}
    G -- "Belum" --> H[/"Terima Pembayaran (Tunai / QRIS) & Ubah Status Bayar"/]
    G -- "Sudah" --> I["Serahkan Pakaian Cucian Bersih ke Pelanggan"]
    H --> J[/"Ubah Status Cucian Menjadi 'SELESAI'"/]
    I --> J
    J --> K(["Selesai"])
```

1. Kasir membuka menu **Status Cucian** untuk memantau beban operasional gerai.
2. Layar menampilkan daftar antrean cucian aktif yang diurutkan secara otomatis dari tenggat waktu janji selesai terdekat.
3. Saat pakaian telah selesai dicuci, dikeringkan, dan disetrika rapi, kasir membuka detail pesanan dan mengubah status menjadi **Siap Ambil**.
4. Tombol WhatsApp pada halaman pesanan otomatis berganti menjadi **Pengingat Ambil**; kasir menekan tombol ini untuk mengirim pesan WhatsApp otomatis ke pelanggan bahwa cucian sudah dapat diambil.
5. Saat pelanggan datang ke gerai untuk mengambil pakaian, kasir memeriksa status pembayaran: jika pesanan belum lunas, kasir menerima pembayaran terlebih dahulu hingga berstatus Lunas.
6. Kasir menyerahkan pakaian bersih kepada pelanggan dan memperbarui status pesanan menjadi **Selesai**.

### 8.3 Alur Pembatalan Pesanan dengan Otorisasi PIN Pemilik

```mermaid
flowchart TD
    A(["Mulai"]) --> B[/"Buka Detail Nota Transaksi yang Akan Dibatalkan"/]
    B --> C[/"Tekan Tombol 'Batalkan Pesanan'"/]
    C --> D{"Peran Pengguna Pemilik (Admin)?"}
    D -- "Ya (Pemilik)" --> E[/"Tampilkan Dialog Konfirmasi Pembatalan (Tanpa Input PIN)"/]
    D -- "Tidak (Kasir)" --> F[/"Tampilkan Dialog Input PIN Otorisasi 6 Digit Pemilik"/]
    F --> G[/"Masukkan 6 Digit Kode PIN Pemilik"/]
    G --> H{"Validasi PIN (SHA-256 Cocok)?"}
    H -- "Salah" --> I[/"Tampilkan Pesan Penolakan (Jeda 30 Detik Setelah 5x Salah)"/]
    H -- "Benar" --> J["Ubah Status Jadi 'BATAL' (Jika Lunas: Status Bayar Jadi 'BELUM')"]
    E --> J
    J --> K[/"Jika Pesanan Lunas: Kembalikan Uang Kas Fisik"/]
    K --> L(["Selesai"])
    I --> L
```

1. Pengguna membuka **detail nota transaksi** yang keliru atau hendak dibatalkan dari daftar transaksi.
2. Pengguna menekan tombol **Batalkan Pesanan** pada menu opsi pengelolaan pesanan di halaman rincian transaksi.
3. Sistem memeriksa peran pengguna: jika akun Pemilik (Admin), sistem menampilkan dialog konfirmasi pembatalan tanpa input PIN; jika akun Kasir, sistem memunculkan kotak input PIN otorisasi 6 digit Pemilik Toko.
4. Untuk akun Kasir, Pemilik toko memasukkan 6 digit kode PIN otorisasi keamanan.
5. Sistem memvalidasi kesesuaian hash SHA-256 PIN: jika salah maka pembatalan ditolak dengan pesan kontekstual dan jeda 30 detik setelah 5 kali salah berturut-turut; jika benar maka status transaksi berubah menjadi **Batal** (dan status pembayaran menjadi **Belum Bayar** apabila sebelumnya Lunas).
6. Jika pesanan sebelumnya sudah Lunas, kasir mengembalikan fisik uang kas kepada pelanggan sesuai nominal yang tercantum pada nota pembatalan.

### 8.4 Alur Rekapitulasi Kas dan Ekspor Excel oleh Pemilik

```mermaid
flowchart TD
    A(["Mulai"]) --> B[/"Buka Menu 'Laporan Keuangan'"/]
    B --> C[/"Pilih Filter Periode: Hari Ini / Bulan Ini / Bebas"/]
    C --> D["Agregasi 5 Metrik Arus Kas Toko Secara Otomatis"]
    D --> E[/"Tampilkan Ringkasan Kartu Metrik Keuangan"/]
    E --> F[/"Tekan Tombol 'Ekspor Excel' di Pojok Layar"/]
    F --> G["Kompilasi Berkas Spreadsheet .xlsx 3 Lembar Kerja"]
    G --> H[/"Buka Lembar Berbagi Android (Kirim WA / Simpan Drive)"/]
    H --> I(["Selesai"])
```

1. Pemilik toko membuka menu **Laporan Keuangan** (khusus akun dengan hak akses Pemilik).
2. Pemilik memilih filter periode laporan yang ingin dianalisis: Hari Ini, Bulan Ini, atau Rentang Tanggal Bebas.
3. Sistem secara otomatis menghitung dan menampilkan 5 kartu metrik arus kas: Total Pemasukan Keseluruhan, Pemasukan Kas Tunai, Pemasukan Non-Tunai, Total Pengeluaran Operasional Toko, dan Laba Bersih Toko Riil.
4. Pemilik menekan tombol **Ekspor Excel** di pojok kanan atas layar.
5. Aplikasi mengolah dan mengompilasi data transaksi menjadi berkas spreadsheet `.xlsx` berisi 3 lembar kerja (Laba Rugi, Rincian Pemasukan Kasir, dan Rincian Pengeluaran Belanja).
6. Lembar berbagi sistem Android terbuka secara otomatis, memungkinkan pemilik langsung mengirim berkas laporan ke WhatsApp pribadi atau menyimpannya ke Google Drive.

---

## 9. Kriteria Pengujian dan Kesiapan Rilis

### 9.1 Kriteria Pengujian Fitur
- Perhitungan total nota selalu menghasilkan angka berakhiran kelipatan Rp 500 terdekat.
- Layanan kiloan menerima angka desimal (contoh: 2.3 kg), sedangkan layanan satuan hanya menerima angka bulat.
- Formulir pesanan tidak bisa disimpan jika pelanggan atau paket layanan belum dipilih.
- Nama pelanggan tercetak jelas dengan huruf tinggi ganda pada kertas thermal 58mm agar terbaca saat digantung di rak pakaian.
- Transaksi yang dibuat saat internet mati otomatis terunggah saat internet kembali tersambung tanpa perlu input manual.
- Penomoran faktur hasil sinkronisasi tidak membuat nomor nota kembar.
- Pembatalan transaksi (baik belum bayar maupun lunas) oleh role Kasir tanpa 6 digit PIN Pemilik selalu ditolak, dan salah PIN 5 kali memicu jeda 30 detik.
- Berkas Excel dapat dibuka dengan normal di Microsoft Excel, Google Sheets, dan WPS Office tanpa ada data yang rusak.

### 9.2 Ringkasan Hasil Pengujian Sistem
Berikut adalah rekapitulasi hasil pengujian teknis yang telah dijalankan sebelum aplikasi diserahkan kepada mitra:

| No | Parameter Pengujian | Metode dan Alat Uji | Hasil Pengujian | Status |
| :---: | :--- | :--- | :--- | :---: |
| 1 | Kualitas Kode Sumber | Analisis kode statis (flutter analyze) | 0 error dan 0 warning | Terpenuhi |
| 2 | Pengujian Unit Logika Bisnis | Pengujian unit & widget otomatis (flutter test) | 58 dari 58 skenario uji lulus | Terpenuhi |
| 3 | Keamanan Basis Data | Audit hak akses RPC dan aturan RLS | Hak akses publik dicabut, proteksi data aktif | Terpenuhi |
| 4 | Kesiapan Berkas Distribusi | Kompilasi mandiri berkas APK Release | Berkas APK Android siap dipasang di perangkat | Terpenuhi |
