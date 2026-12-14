import 'package:supabase_flutter/supabase_flutter.dart';

/// Application-level authentication exception with user-friendly messages.
class AppAuthException implements Exception {
  const AppAuthException(this.message, {this.originalError});

  final String message;
  final Object? originalError;

  factory AppAuthException.fromError(Object error) {
    if (error is AppAuthException) return error;

    if (error is AuthException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('invalid login credentials')) {
        return AppAuthException(
          'Email atau password salah. Silakan periksa kembali.',
          originalError: error,
        );
      }
      if (lower.contains('email not confirmed')) {
        return AppAuthException(
          'Email belum dikonfirmasi. Silakan cek kotak masuk email Anda.',
          originalError: error,
        );
      }
      if (lower.contains('user already registered') ||
          lower.contains('already been registered')) {
        return AppAuthException(
          'Email ini sudah terdaftar. Silakan masuk atau gunakan email lain.',
          originalError: error,
        );
      }
      if (lower.contains('password should be at least')) {
        return AppAuthException(
          'Password terlalu pendek. Gunakan minimal 6 karakter.',
          originalError: error,
        );
      }
      if (lower.contains('provider is not enabled') ||
          lower.contains('unsupported provider')) {
        return AppAuthException(
          'Pendaftaran dengan Google belum diaktifkan pada proyek Supabase. Aktifkan Google OAuth di Dashboard Supabase atau daftar dengan email.',
          originalError: error,
        );
      }
      if (lower.contains('rate limit') || lower.contains('too many requests')) {
        return AppAuthException(
          'Terlalu banyak percobaan. Tunggu beberapa saat lalu coba lagi.',
          originalError: error,
        );
      }
      return AppAuthException(error.message, originalError: error);
    }

    if (error is StorageException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('bucket') && lower.contains('not found')) {
        return AppAuthException(
          'Bucket penyimpanan "dokumen_legalitas" belum tersedia di Supabase Storage. Jalankan skrip migrasi SQL terlebih dahulu.',
          originalError: error,
        );
      }
      return AppAuthException(
        'Gagal mengunggah dokumen legalitas: ${error.message}',
        originalError: error,
      );
    }

    if (error is PostgrestException) {
      if (error.code == '23505') {
        return AppAuthException(
          'Data dengan email tersebut sudah terdaftar di sistem.',
          originalError: error,
        );
      }
      if (error.code == '42501') {
        return AppAuthException(
          'Akses ditolak oleh kebijakan keamanan (RLS). Pastikan sesi akun valid.',
          originalError: error,
        );
      }
      return AppAuthException(
        'Gagal mengakses data akun: ${error.message}',
        originalError: error,
      );
    }

    if (error is FormatException) {
      return AppAuthException(error.message, originalError: error);
    }

    return AppAuthException(
      'Terjadi kesalahan autentikasi. Silakan coba lagi.',
      originalError: error,
    );
  }

  @override
  String toString() => 'AppAuthException($message)';
}
