# Database Schema (Supabase / PostgreSQL)

Dokumentasi arsitektur dan struktur tabel database PostgreSQL pada Supabase untuk aplikasi **MOMent Laundry (LaundryPro POS)**.

---

## 1. users
Terhubung langsung dengan `auth.users` Supabase. Menyimpan data profil pengguna, nomor telepon, dan role otorisasi.
* `id` (UUID, Primary Key, Foreign Key -> `auth.users(id)` ON DELETE CASCADE)
* `full_name` (Text, NOT NULL) - Nama lengkap kasir atau admin
* `phone` (Text, NOT NULL) - Nomor kontak / WhatsApp
* `role` (Text, NOT NULL, DEFAULT `'KASIR'`) - Check Constraint: `role IN ('ADMIN', 'KASIR')`
* `created_at` (Timestamptz, DEFAULT `now()`)

---

## 2. customers
Menyimpan data buku pelanggan laundry untuk pencatatan transaksi kasir dan pengiriman nota WhatsApp.
* `id` (UUID, Primary Key, DEFAULT `gen_random_uuid()`)
* `name` (Text, NOT NULL) - Nama pelanggan
* `phone` (Text, NOT NULL, UNIQUE) - Nomor WhatsApp unik (mencegah duplikasi pelanggan)
* `address` (Text, Nullable) - Alamat domisili atau catatan antar-jemput
* `created_at` (Timestamptz, DEFAULT `now()`)

---

## 3. services
Menyimpan katalog master layanan laundry (dikelola oleh Admin).
* `id` (UUID, Primary Key, DEFAULT `gen_random_uuid()`)
* `name` (Text, NOT NULL) - Contoh: "Cuci Komplit Reguler", "Bed Cover Besar", "Gorden Tebal"
* `unit_type` (Text, NOT NULL) - Check Constraint: `unit_type IN ('KILOAN', 'SATUAN', 'METER')`
* `price` (Numeric, NOT NULL, DEFAULT `0`) - Harga satuan per unit (Rp)
* `duration` (Integer, NOT NULL, DEFAULT `2`) - Lama pengerjaan default
* `duration_unit` (Text, NOT NULL, DEFAULT `'HARI'`) - Check Constraint: `duration_unit IN ('HARI', 'JAM')`
* `description` (Text, Nullable) - Keterangan rincian pengerjaan layanan
* `created_at` (Timestamptz, DEFAULT `now()`)

---

## 4. payment_methods
Menyimpan metode pembayaran yang diterima outlet laundry (dikelola oleh Admin).
* `id` (UUID, Primary Key, DEFAULT `gen_random_uuid()`)
* `name` (Text, NOT NULL) - Contoh: "Tunai", "QRIS", "Transfer Bank BCA"
* `category` (Text, NOT NULL, DEFAULT `'NON_CASH'`) - Check Constraint: `category IN ('CASH', 'NON_CASH')`
* `description` (Text, Nullable) - Nomor rekening, nama pemilik, atau instruksi bayar
* `is_active` (Boolean, NOT NULL, DEFAULT `true`) - Status aktif / nonaktif metode bayar
* `created_at` (Timestamptz, DEFAULT `now()`)

---

## 5. transactions
Tabel pesanan utama yang mencatat seluruh transaksi cucian masuk, status pengerjaan, status bayar, dan janji selesai.
* `id` (UUID, Primary Key, DEFAULT `gen_random_uuid()`)
* `invoice_number` (Text, NOT NULL, UNIQUE) - Format Online: `INV-YYYYMMDD-001` / Format Offline: `INV-YYYYMMDD-OFF001`
* `user_id` (UUID, NOT NULL, Foreign Key -> `users(id)` ON DELETE RESTRICT) - Petugas kasir/admin pembuat order
* `customer_id` (UUID, NOT NULL, Foreign Key -> `customers(id)` ON DELETE RESTRICT) - Relasi ke data pelanggan
* `total_amount` (Numeric, NOT NULL, DEFAULT `0`) - Total tagihan akhir transaksi (Rp)
* `payment_status` (Text, NOT NULL, DEFAULT `'BELUM'`) - Check Constraint: `payment_status IN ('LUNAS', 'BELUM')`
* `order_status` (Text, NOT NULL, DEFAULT `'ANTREAN'`) - Check Constraint: `order_status IN ('ANTREAN', 'DIPROSES', 'SIAP AMBIL', 'SIAP_AMBIL', 'SELESAI', 'DIAMBIL', 'BATAL')`
* `payment_method` (Text, Nullable) - Metode pembayaran terpilih (misal: "Tunai", "QRIS", "BCA")
* `paid_at` (Timestamptz, Nullable) - Waktu pelunasan transaksi
* `notes` (Text, Nullable) - Catatan khusus cucian dari pelanggan (misal: "Jangan pakai pelembut", "Kerah kotor")
* `est_completed_at` (Timestamptz, Nullable) - Estimasi janji cucian selesai (dihitung otomatis dari durasi layanan)
* `created_at` (Timestamptz, DEFAULT `now()`) - Waktu transaksi masuk

---

## 6. transaction_items
Tabel relasi detail multi-layanan per transaksi (satu transaksi dapat terdiri dari beberapa layanan kiloan, satuan, atau meteran).
* `id` (UUID, Primary Key, DEFAULT `gen_random_uuid()`)
* `transaction_id` (UUID, NOT NULL, Foreign Key -> `transactions(id)` ON DELETE CASCADE)
* `service_id` (UUID, NOT NULL, Foreign Key -> `services(id)` ON DELETE RESTRICT)
* `quantity` (Numeric, NOT NULL, DEFAULT `1`) - Jumlah kuantitas (desimal untuk Kg, bulat untuk Pcs/Meter)
* `subtotal` (Numeric, NOT NULL, DEFAULT `0`) - Subtotal = `quantity × price`

---

## 7. expenses
Pencatatan pengeluaran operasional harian outlet untuk pelaporan arus kas (cash flow).
* `id` (UUID, Primary Key, DEFAULT `gen_random_uuid()`)
* `description` (Text, NOT NULL) - Deskripsi pengeluaran (misal: "Beli Deterjen 5L", "Listrik Bulanan")
* `amount` (Numeric, NOT NULL, DEFAULT `0`) - Nominal biaya pengeluaran (Rp)
* `expense_date` (Date, NOT NULL, DEFAULT `current_date`) - Tanggal pengeluaran
* `user_id` (UUID, NOT NULL, Foreign Key -> `users(id)` ON DELETE RESTRICT) - Petugas pencatat
* `created_at` (Timestamptz, DEFAULT `now()`)

---

## 8. Relasi Antar Tabel (Entity Relationship)
```mermaid
erDiagram
    users ||--o{ transactions : "membuat"
    users ||--o{ expenses : "mencatat"
    customers ||--o{ transactions : "memiliki"
    transactions ||--|{ transaction_items : "berisi"
    services ||--o{ transaction_items : "dirujuk"
    payment_methods ||--o{ transactions : "opsional dirujuk"
```

---

## 9. Keamanan & Row Level Security (RLS)
Seluruh tabel (`users`, `customers`, `services`, `payment_methods`, `transactions`, `transaction_items`, `expenses`) telah dilindungi **Row Level Security (RLS)**:
- Pengguna yang telah diautentikasi (`authenticated`) memiliki hak akses penuh membaca dan menulis data operasional outlet.
- Pendaftaran akun baru publik (`anon`) dibatasi hanya dapat membuat baris profil di tabel `users` dengan `auth.uid() = id`.
- Function bawaan `admin_set_user_password` dan `admin_ensure_cashier_account` diproteksi `SECURITY DEFINER` dengan verifikasi role `ADMIN`.
