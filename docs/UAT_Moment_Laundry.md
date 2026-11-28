# DOKUMEN USER ACCEPTANCE TESTING (UAT)
## Sistem Informasi Kasir dan Manajemen Operasional MOMent Laundry

| Atribut | Keterangan |
| :--- | :--- |
| Kode Dokumen | UAT/TPLM-SE4802/ML/01 |
| Versi Dokumen | 1.1 |
| Versi Aplikasi | v1.0.0 (Android APK Release) |
| Mata Kuliah | Teknologi Perangkat Lunak untuk Masyarakat (TPLM) |
| Mitra Pengujian | MOMent Laundry (Jl. STT Telkom No. 3, Sukapura, Dayeuhkolot, Kab. Bandung) |
| Penyusun | Kelompok TPLM - Kelas SE-48-02 |
| Program Studi | S1 Rekayasa Perangkat Lunak, Fakultas Informatika, Universitas Telkom |
| Tanggal Pengujian | .......................................................... 2026 |

---

## 1. PENDAHULUAN DAN INFORMASI PENGUJIAN

### 1.1 Kontrol Dokumen
| Versi | Tanggal | Penyusun | Keterangan |
| :---: | :---: | :--- | :--- |
| 1.0 | .................... 2026 | Kelompok TPLM SE-48-02 | Draf awal dokumen UAT. |
| 1.1 | .................... 2026 | Kelompok TPLM SE-48-02 | Penambahan logo Telkom University, perapian cover dan istilah, serta perbaikan nomor halaman. |

### 1.2 Tujuan Pengujian
Pengujian User Acceptance Testing (UAT) ini bertujuan untuk memverifikasi kesesuaian fungsi aplikasi kasir Android MOMent Laundry (versi 1.0.0) terhadap kebutuhan operasional gerai dan spesifikasi pada Product Requirement Document (PRD). Pengujian dilakukan secara langsung bersama pengelola dan kasir MOMent Laundry sebelum sistem digunakan pada operasional harian.

### 1.3 Ruang Lingkup dan Batasan
Ruang lingkup modul yang diuji pada UAT ini meliputi:
- **Modul A:** Autentikasi dan pembagian hak akses (Pemilik dan Kasir).
- **Modul B:** Pengelolaan master layanan (34 layanan gerai) dan buku data pelanggan.
- **Modul C:** Transaksi kasir POS multi-layanan, pembulatan kelipatan Rp 500, dan status bayar.
- **Modul D:** Manajemen status pengerjaan cucian dan otorisasi pembatalan dengan PIN Pemilik.
- **Modul E:** Koneksi dan pencetakan struk multifungsi pada printer thermal Bluetooth 58mm.
- **Modul F:** Pengiriman nota transaksi, pengingat pengambilan via WhatsApp, dan kustomisasi ketentuan nota.
- **Modul G:** Pencatatan pengeluaran, laporan keuangan (ekspor Excel `.xlsx` 3 sheet), serta transaksi mode offline dan sinkronisasi otomatis.

Batasan di luar pengujian sistem:
- Penimbangan berat cucian tetap menggunakan timbangan digital fisik gerai lalu diinput manual ke aplikasi.
- Verifikasi pembayaran QRIS dilakukan kasir secara manual melalui aplikasi merchant sebelum menandai transaksi lunas.
- Sistem tidak mencakup aplikasi terpisah untuk pelanggan umum.

### 1.4 Lingkungan Pengujian
| Komponen | Spesifikasi |
| :--- | :--- |
| Perangkat Uji (Smartphone) | Android (Merk/Tipe & Versi OS: .................................................................) |
| Versi Aplikasi | MOMent Laundry v1.0.0 (APK Release) |
| Perangkat Pendukung | Printer Thermal Bluetooth 58mm (Kertas roll 57x40mm) |
| Basis Data Server | Supabase PostgreSQL |
| Penyimpanan Lokal | SharedPreferences (Antrean Offline-First) |
| Kondisi Jaringan | Online (WiFi / Seluler) dan Offline (Mode Pesawat) |
| Akun Uji | Akun Pemilik (Owner) dan Akun Kasir (`kasir@momentlaundry.com`) |

### 1.5 Dokumen Referensi
Product Requirement Document (PRD) Sistem Informasi Kasir dan Manajemen Operasional MOMent Laundry (Kebutuhan Fungsional FR-01 s.d. FR-32 dan Kebutuhan Non-Fungsional NFR-01 s.d. NFR-10).

---

## 2. KRITERIA PENERIMAAN DAN KLASIFIKASI TEMUAN

### 2.1 Definisi Status Pengujian
- **Lulus:** Sistem berjalan sesuai langkah uji dan menghasilkan keluaran yang sama dengan hasil yang diharapkan.
- **Gagal:** Sistem menampilkan galat, berhenti paksa (crash), atau hasil tidak sesuai dengan kebutuhan operasional.
- **Tertunda:** Skenario tidak dapat dijalankan karena kendala prasyarat atau perangkat keras saat pengujian.

### 2.2 Klasifikasi Tingkat Keparahan Temuan
| Tingkat Keparahan | Definisi Dampak terhadap Operasional |
| :--- | :--- |
| **Kritis** | Menyebabkan aplikasi berhenti paksa, transaksi gagal tersimpan, data hilang, atau celah otorisasi keamanan. |
| **Mayor** | Fungsi utama tidak berjalan semestinya (misal salah hitung total atau gagal cetak), namun tidak mematikan seluruh aplikasi. |
| **Minor** | Ketidaksesuaian kecil pada tampilan, teks, atau tata letak yang tidak menghambat transaksi kasir. |

### 2.3 Kriteria Kelulusan UAT
Aplikasi dinyatakan lulus uji terima apabila seluruh 20 skenario pengujian telah dijalankan, tidak terdapat temuan berstatus Kritis atau Mayor yang belum diselesaikan, dan Berita Acara Persetujuan ditandatangani oleh perwakilan MOMent Laundry.

---

## 3. PELAKSANAAN PERTEMUAN DAN DAFTAR HADIR UAT ONSITE

| Parameter | Keterangan |
| :--- | :--- |
| Hari / Tanggal | ...................................................., ........ ............................ 2026 |
| Waktu | ................ WIB s.d. ................ WIB |
| Lokasi Pertemuan | Gerai MOMent Laundry, Jl. STT Telkom No. 3, Sukapura, Dayeuhkolot, Kab. Bandung |
| Agenda Pertemuan | 1. Demonstrasi singkat alur sistem.<br>2. Uji coba langsung seluruh skenario oleh pengelola dan kasir gerai.<br>3. Pencatatan hasil, kendala/masukan, dan penandatanganan Berita Acara UAT. |

### 3.1 Daftar Hadir Pertemuan
| No | Nama Lengkap | Instansi / Pihak | Peran / Jabatan | Tanda Tangan |
| :-: | :--- | :--- | :--- | :---: |
| 1 | | MOMent Laundry | Pemilik / Pengelola | |
| 2 | | MOMent Laundry | Kasir / Operator | |
| 3 | | Kelompok TPLM SE-48-02 | Tim Pengembang | |
| 4 | | Kelompok TPLM SE-48-02 | Tim Pengembang | |
| 5 | | Kelompok TPLM SE-48-02 | Tim Pengembang | |
| 6 | | Kelompok TPLM SE-48-02 | Tim Pengembang | |

---

## 4. SKENARIO DAN LEMBAR PENGUJIAN USER ACCEPTANCE TESTING

Pengujian dilakukan pada setiap skenario berikut dengan memberi tanda centang pada kolom Status ([ ] Lulus atau [ ] Gagal), mencatat hasil pengamatan pada kolom Hasil Aktual bila diperlukan, serta membubuhkan paraf penguji.

| ID | Ref PRD | Skenario dan Langkah Pengujian | Hasil yang Diharapkan | Hasil Aktual | Status | Paraf |
| :-: | :-: | :--- | :--- | :--- | :---: | :-: |
| **Modul A: Autentikasi dan Pembagian Hak Akses** | | | | | | |
| **UAT-01** | FR-01, FR-02 | Login akun Pemilik dengan email dan kata sandi valid; keluar lalu buka kembali halaman login. | Berhasil masuk ke beranda Pemilik; email terakhir tersimpan otomatis pada kolom input email. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-02** | FR-01 | Uji negatif: masuk menggunakan email valid dan kata sandi yang salah. | Sistem menolak akses masuk dan menampilkan pesan kesalahan dalam Bahasa Indonesia. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-03** | FR-04, FR-05 | Login menggunakan akun Kasir (`kasir@momentlaundry.com`), lalu periksa daftar menu yang tersedia. | Kasir hanya dapat mengakses Beranda (tanpa kartu omset), Kasir POS, Antrean, Pelanggan, dan Printer. Menu Laporan Keuangan, Layanan, Metode Pembayaran, dan Pengeluaran tidak tampil. | | [ ] Lulus<br>[ ] Gagal | |
| **Modul B: Master Layanan dan Data Pelanggan** | | | | | | |
| **UAT-04** | FR-06, FR-07 | Pada akun Pemilik, buka Master Layanan, periksa 34 layanan gerai, lalu uji tambah dan ubah 1 layanan percobaan. | Daftar layanan tampil sesuai papan harga gerai (Kiloan, Satuan, Meteran; durasi Hari/Jam); perubahan tersimpan ke database. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-05** | FR-08, FR-09 | Tambah pelanggan baru dengan huruf kecil (contoh: `budi santoso`, `081234567890`), lalu coba input ulang nomor sama dengan awalan `6281234567890`. | Nama pelanggan otomatis menjadi kapital awal kata (`Budi Santoso`); sistem mendeteksi nomor kembar dan menolak duplikasi data. | | [ ] Lulus<br>[ ] Gagal | |
| **Modul C: Transaksi Kasir (POS)** | | | | | | |
| **UAT-06** | FR-10, FR-11, FR-12 | Buat 1 pesanan menggabungkan Cuci Kiloan (2 Hari) berat `2,5 kg` + Kemeja `1 pcs` + Bed Cover Besar (3 Hari) `1 pcs`. | Seluruh layanan masuk dalam satu keranjang transaksi; kiloan menerima angka desimal (`+0.5`), sedangkan satuan dikunci pada bilangan bulat. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-07** | FR-14, FR-16 | Uji pembulatan kelipatan Rp 500 dengan Cuci Kiloan (2 Hari, Rp 7.000/kg) berat `2,3 kg` (subtotal Rp 16.100) dan `2,2 kg` (subtotal Rp 15.400). | Total tagihan otomatis dibulatkan ke Rp 16.000 dan Rp 15.500; estimasi tanggal selesai mengikuti durasi layanan terlama di keranjang. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-08** | FR-17 | Pilih status `LUNAS` lalu coba simpan tanpa memilih metode bayar; selanjutnya pilih `Tunai` atau `QRIS`. Uji juga simpan dengan status `BELUM`. | Saat `LUNAS`, pilihan metode bayar default kosong dan wajib dipilih sebelum simpan. Saat `BELUM`, metode bayar kosong dan nota tersimpan sebagai belum lunas. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-09** | FR-18 | Tekan Simpan Transaksi saat pelanggan atau layanan kosong; lalu isi 1 layanan dan tekan tombol kembali (Back) perangkat Android. | Sistem menolak penyimpanan form kosong. Penekanan tombol kembali saat form terisi memunculkan dialog konfirmasi agar input kasir tidak hilang. | | [ ] Lulus<br>[ ] Gagal | |
| **Modul D: Status Cucian dan Keamanan Pembatalan** | | | | | | |
| **UAT-10** | FR-19, FR-22 | Buka menu Status Cucian, periksa urutan antrean aktif, lalu ubah status pesanan bertahap: `ANTREAN` -> `DIPROSES` -> `SIAP AMBIL` -> `SELESAI`. | Antrean aktif diurutkan dari janji selesai terdekat; pesanan lewat tenggat bertanda merah; perubahan status tersimpan dan pindah ke tab riwayat saat `SELESAI`. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-11** | FR-20 | Pada pesanan berstatus `BELUM` bayar, ubah status cucian langsung menjadi `SELESAI`. | Sistem menampilkan dialog peringatan agar kasir memastikan pembayaran diterima sebelum pakaian diserahkan kepada pelanggan. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-12** | FR-21 | Login akun Kasir: uji batalkan 1 pesanan `BELUM` bayar dan 1 pesanan `LUNAS` dengan mencoba PIN salah (hingga 5x salah untuk uji jeda 30 detik), lalu masukkan PIN Pemilik 6 digit yang benar. | Kedua jenis pesanan (`BELUM` dan `LUNAS`) meminta PIN 6 digit Pemilik untuk akun Kasir, menolak PIN salah dengan jeda 30 detik setelah 5x salah, dan berubah menjadi `BATAL` saat PIN Pemilik benar. | | [ ] Lulus<br>[ ] Gagal | |
| **Modul E: Cetak Struk Printer Thermal Bluetooth** | | | | | | |
| **UAT-13** | FR-23 | Buka Pengaturan Printer, aktifkan Bluetooth, pindai perangkat, sambungkan ke printer thermal 58mm, lalu jalankan uji cetak (`Test Print`). | Printer terhubung, MAC address tersimpan otomatis pada perangkat, dan struk uji tercetak jelas. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-14** | FR-24 | Cetak struk dari transaksi yang baru disimpan menggunakan printer thermal 58mm (kertas 57x40mm). | Tercetak 1 lembar struk multifungsi berisi nama dan alamat MOMent Laundry, nama pelanggan berukuran tinggi ganda sebagai label pakaian, nomor nota, rincian 3 kolom, total bayar, dan estimasi selesai. | | [ ] Lulus<br>[ ] Gagal | |
| **Modul F: Nota Digital dan Pengingat WhatsApp** | | | | | | |
| **UAT-15** | FR-25, FR-26 | Tekan tombol kirim WhatsApp pada dialog transaksi berhasil. | Aplikasi WhatsApp terbuka otomatis dengan pesan berisi nomor nota, tanggal masuk, estimasi selesai, rincian layanan, total tagihan, status bayar, dan 6 poin syarat ketentuan (tanpa status pengerjaan). | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-16** | FR-27, FR-28 | Ubah status pesanan ke `SIAP AMBIL` lalu tekan tombol pengingat WA; pada akun Pemilik buka Pengaturan Ketentuan Nota dan uji pratinjau pesan. | Pesan pengingat pengambilan terbuka di WhatsApp; pratinjau syarat nota pada akun Pemilik tampil real-time serta dapat disimpan dan direset ke standar. | | [ ] Lulus<br>[ ] Gagal | |
| **Modul G: Laporan Keuangan, Pengeluaran, dan Mode Offline** | | | | | | |
| **UAT-17** | FR-29, FR-30, FR-31 | Pada akun Pemilik, catat 1 pengeluaran toko, buka Laporan Keuangan, uji filter periode, lalu uji tombol sembunyikan omset di beranda. | Pengeluaran memotong kalkulasi laba bersih; 5 metrik arus kas (Total Pemasukan, Tunai, Non-Tunai, Pengeluaran, Laba Bersih) sesuai; status sembunyi omset tetap tersimpan setelah aplikasi dibuka ulang. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-18** | FR-32 | Tekan tombol Ekspor Excel pada Laporan Keuangan lalu buka berkas `.xlsx` yang dihasilkan. | Berkas Excel terunduh dan dapat dibuka dengan 3 lembar kerja (Ringkasan Keuangan, Rincian Pemasukan, Rincian Pengeluaran). | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-19** | NFR-01, NFR-02 | Aktifkan Mode Pesawat (matikan WiFi dan data seluler), buat 1 transaksi baru di POS, lalu cetak struk. | Aplikasi tetap berjalan normal; transaksi tersimpan di penyimpanan lokal perangkat dengan format nomor `INV-YYYYMMDD-OFFxxxxx` dan struk tetap tercetak. | | [ ] Lulus<br>[ ] Gagal | |
| **UAT-20** | NFR-03, NFR-04 | Matikan Mode Pesawat hingga koneksi internet aktif kembali, tunggu sinkronisasi otomatis. | Antrean pending sinkronisasi menjadi 0 dan transaksi offline masuk ke basis data server tanpa menimbulkan nomor nota ganda. | | [ ] Lulus<br>[ ] Gagal | |

---

## 5. LOG TEMUAN DAN KENDALA PENGUJIAN (DEFECT LOG)

Diisi apabila selama pengujian ditemukan status Gagal, ketidaksesuaian alur, atau permintaan penyesuaian dari pihak mitra.

| No | ID Uji | Deskripsi Temuan / Masukan | Keparahan (Kritis/Mayor/Minor) | Rencana Perbaikan | Status |
| :-: | :---: | :--- | :--- | :--- | :--- |
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |
| 4 | | | | | |
| 5 | | | | | |
| 6 | | | | | |

---

## 6. REKAPITULASI HASIL DAN BERITA ACARA PENGESAHAN UAT

### 6.1 Rekapitulasi Hasil Pengujian
| Total Skenario | Lulus | Gagal | Tertunda | Persentase Lulus |
| :---: | :---: | :---: | :---: | :---: |
| **20** | | | | ........... % |

### 6.2 Catatan dan Masukan Pihak Mitra
*(Diisi oleh Pemilik / Kasir MOMent Laundry)*

> <br><br>

### 6.3 Berita Acara Persetujuan (UAT Sign-Off)

Pada hari ini, .........................., tanggal ........ bulan .......................... tahun 2026, bertempat di gerai MOMent Laundry, Jalan STT Telkom No. 3, Sukapura, Dayeuhkolot, Kabupaten Bandung, telah dilaksanakan pengujian User Acceptance Testing (UAT) atas Aplikasi Kasir dan Manajemen Operasional MOMent Laundry versi 1.0.0 antara Tim Pengembang Kelompok TPLM (Kelas SE-48-02) dengan pihak MOMent Laundry.

Berdasarkan hasil pengujian skenario pada Bab 4 dan catatan temuan pada Bab 5, maka aplikasi dinyatakan:

- **[  ] DITERIMA :** Aplikasi telah memenuhi spesifikasi kebutuhan dan siap digunakan untuk operasional harian gerai.
- **[  ] DITERIMA DENGAN CATATAN :** Aplikasi diterima dengan ketentuan perbaikan temuan pada Bab 5 diselesaikan paling lambat tanggal ..........................
- **[  ] DITOLAK :** Aplikasi belum memenuhi syarat kelayakan fungsional dan harus diuji ulang setelah perbaikan.

Demikian Berita Acara Pengujian User Acceptance Testing (UAT) ini dibuat untuk digunakan sebagaimana mestinya dalam kegiatan mata kuliah Teknologi Perangkat Lunak untuk Masyarakat (TPLM) dan serah terima penggunaan sistem.

| Pihak Mitra,<br>Pemilik / Pengelola MOMent Laundry | Pihak Pengembang,<br>Perwakilan Kelompok TPLM SE-48-02 |
| :---: | :---: |
| <br><br><br>( .................................................. )<br>*Tanda Tangan dan Cap Gerai* | <br><br><br>( .................................................. )<br>NIM. ............................................. |

Mengetahui,  
Dosen Pembimbing Mata Kuliah TPLM  
Program Studi S1 Rekayasa Perangkat Lunak, Fakultas Informatika  
Universitas Telkom  

<br><br><br>

( .................................................................... )  
NIP. ...............................................................

---

## LAMPIRAN: DOKUMENTASI PELAKSANAAN UAT ONSITE

| [ Tempel Foto Dokumentasi ] | [ Tempel Foto Dokumentasi ] |
| :---: | :---: |
| **Gambar 1. Pengoperasian aplikasi oleh pengelola/kasir di meja kasir MOMent Laundry.** | **Gambar 2. Hasil cetak struk multifungsi pada kertas thermal Bluetooth 58mm.** |
| [ Tempel Foto Dokumentasi ] | [ Tempel Foto Dokumentasi ] |
| **Gambar 3. Penandatanganan Berita Acara UAT oleh pihak MOMent Laundry.** | **Gambar 4. Foto bersama tim pengembang dengan pihak MOMent Laundry di gerai.** |
