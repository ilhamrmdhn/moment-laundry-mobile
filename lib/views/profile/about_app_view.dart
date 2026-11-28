import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_config.dart';

class AboutAppView extends StatelessWidget {
  const AboutAppView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Tentang Kami'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Apa itu MOMent Laundry?
              const Text(
                'Apa itu MOMent Laundry?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'MOMent Laundry adalah sistem informasi kasir dan manajemen operasional yang dikembangkan secara khusus untuk gerai MOMent Laundry. Aplikasi ini dirancang untuk mendigitalkan seluruh alur kerja meja depan, mulai dari penerimaan cucian, pemantauan antrean pengerjaan, pencetakan struk dan label pakaian, hingga rekapitulasi keuangan gerai secara terpusat.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 20),

              // 2. Mengapa MOMent Laundry?
              const Text(
                'Mengapa MOMent Laundry?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              _buildNumberedList([
                'Operasional kasir tetap berjalan lancar saat jaringan internet gerai terputus (Offline-First)',
                'Format struk ganda: berfungsi sebagai nota pembayaran sekaligus label identitas pakaian',
                'Pengiriman nota digital dan pesan pengingat siap ambil otomatis via WhatsApp',
                'Pencegahan selisih kas meja depan melalui otorisasi 6 digit PIN Owner',
                'Rekapitulasi arus kas otomatis tanpa beban biaya langganan bulanan bagi gerai',
              ]),

              const SizedBox(height: 20),

              // 3. Fitur Unggulan
              const Text(
                'Fitur Unggulan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              _buildNumberedList([
                'Pencatatan transaksi multi-layanan (Kiloan, Satuan, dan Meteran) dalam satu nota',
                'Perhitungan subtotal dan pembulatan otomatis ke kelipatan Rp 500 terdekat',
                'Pemantauan antrean cucian aktif berdasarkan janji selesai terdekat',
                'Pencetakan cepat ke printer thermal Bluetooth 58mm gerai',
                'Ekspor laporan keuangan berkala ke berkas spreadsheet Excel (.xlsx)',
              ]),

              const SizedBox(height: 20),

              // 4. Privasi & Keamanan
              const Text(
                'Privasi & Keamanan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Keamanan dan integritas data operasional gerai MOMent Laundry merupakan prioritas utama. Seluruh akses pengguna dibatasi secara ketat berdasarkan hak akses peran (Pemilik dan Kasir), serta dilindungi oleh sistem keamanan basis data dan verifikasi PIN otorisasi yang terenkripsi.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 20),

              // 5. Tim Pengembang
              const Text(
                'Tim Pengembang',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Dikembangkan secara khusus untuk mitra MOMent Laundry oleh Kelompok TPLM Telkom University, Kelas SE-48-02.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 26),

              // Footer Version
              Center(
                child: Text(
                  AppConfig.appVersion,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNumberedList(List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items.asMap().entries.map((entry) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '${entry.key + 1}.  ${entry.value}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.5,
              fontWeight: FontWeight.normal,
            ),
          ),
        );
      }).toList(),
    );
  }
}
