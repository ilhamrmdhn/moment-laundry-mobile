import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ErrorHelper {
  /// Deteksi apakah sebuah error/exception disebabkan oleh masalah konektivitas jaringan/internet
  static bool isNetworkError(dynamic error) {
    if (error == null) return false;
    if (error is SocketException) return true;
    final errStr = error.toString().toLowerCase();
    return errStr.contains('socket') ||
        errStr.contains('clientexception') ||
        errStr.contains('failed host lookup') ||
        errStr.contains('failed host') ||
        errStr.contains('no address associated with hostname') ||
        errStr.contains('network') ||
        errStr.contains('timeout') ||
        errStr.contains('connection refused') ||
        errStr.contains('connection closed') ||
        errStr.contains('connection') ||
        errStr.contains('handshake');
  }

  /// Mengonversi error teknis/mesin (SocketException, ClientException, PostgrestException, dsb)
  /// menjadi pesan bahasa manusia yang ramah, sopan, dan jelas bagi pengguna awam.
  static String getHumanReadableMessage(
    dynamic error, {
    String defaultMessage =
        'Terjadi kendala pada sistem. Silakan coba beberapa saat lagi.',
  }) {
    if (error == null) return defaultMessage;

    // Catat log teknis di konsol debugger tanpa mengekspos ke UI pengguna
    debugPrint('[Technical Error Log]: $error');

    // 1. Deteksi Masalah Jaringan / Internet / DNS Lookup
    if (isNetworkError(error)) {
      return 'Koneksi internet terputus. Pastikan perangkat Anda terhubung ke internet.';
    }

    // 2. Deteksi Error dari Supabase Postgrest (Database)
    if (error is PostgrestException) {
      final code = error.code ?? '';
      final msg = error.message.toLowerCase();

      if (code == '23505' ||
          msg.contains('unique') ||
          msg.contains('duplicate')) {
        if (msg.contains('phone')) {
          return 'Nomor WhatsApp/telepon sudah terdaftar pada pelanggan lain.';
        }
        if (msg.contains('invoice')) {
          return 'Nomor nota sudah terdaftar.';
        }
        return 'Data ini sudah terdaftar sebelumnya.';
      }
      if (code == '23503' ||
          msg.contains('foreign key') ||
          msg.contains('violates foreign key')) {
        return 'Data tidak dapat dihapus karena masih digunakan dalam riwayat transaksi.';
      }
      if (code == '42501' ||
          msg.contains('permission') ||
          msg.contains('policy')) {
        return 'Akses ditolak. Anda tidak memiliki izin untuk melakukan aksi ini.';
      }
      if (code == 'PGRST116' || msg.contains('0 rows')) {
        return 'Data tidak ditemukan di server.';
      }
      return error.message;
    }

    // 3. Deteksi Error dari Supabase Auth
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials') ||
          msg.contains('invalid credentials')) {
        return 'Email atau kata sandi salah. Silakan periksa kembali.';
      }
      if (msg.contains('email already in use') ||
          msg.contains('user already registered') ||
          msg.contains('already registered')) {
        return 'Email sudah terdaftar. Silakan gunakan email lain atau masuk.';
      }
      if (msg.contains('password should be at least')) {
        return 'Kata sandi minimal 6 karakter.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Email belum diverifikasi. Silakan periksa kotak masuk email Anda.';
      }
      if (msg.contains('too many requests') || msg.contains('rate limit')) {
        return 'Terlalu banyak percobaan. Silakan tunggu beberapa menit sebelum mencoba lagi.';
      }
      if (msg.contains('user not found')) {
        return 'Akun tidak ditemukan. Silakan periksa kembali email Anda.';
      }
      if (msg.contains('invalid email')) {
        return 'Format alamat email tidak valid.';
      }
      return 'Email atau kata sandi tidak sesuai. Silakan periksa kembali.';
    }

    // 4. Default Fallback ramah pengguna
    return defaultMessage;
  }
}

