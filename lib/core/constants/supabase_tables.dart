/// Exact Supabase `public` table, column, and storage bucket names for KarierHub.
/// Keep synchronized with `docs/supabase_schema.md`.
class SupabaseTables {
  const SupabaseTables._();

  static const String pengguna = 'pengguna';
  static const String pelamar = 'pelamar';
  static const String perusahaan = 'perusahaan';
  static const String lowonganPekerjaan = 'lowongan_pekerjaan';
  static const String lamaran = 'lamaran';
  static const String keahlianPelamar = 'keahlian_pelamar';
  static const String pendidikanPelamar = 'pendidikan_pelamar';
  static const String pengalamanPelamar = 'pengalaman_pelamar';
  static const String auditLogs = 'audit_logs';
  static const String notifikasi = 'notifikasi';
}

class SupabaseBuckets {
  const SupabaseBuckets._();

  static const String cvPelamar = 'cv_pelamar';
  static const String dokumenLegalitas = 'dokumen_legalitas';
}

class PenggunaColumns {
  const PenggunaColumns._();

  static const String penggunaId = 'pengguna_id';
  static const String namaLengkap = 'nama_lengkap';
  static const String email = 'email';
  static const String peran = 'peran';
  static const String statusAktif = 'status_aktif';
  static const String setujuSyaratPada = 'setuju_syarat_pada';
  static const String dibuatPada = 'dibuat_pada';
  static const String diperbaruiPada = 'diperbarui_pada';
}

class PelamarColumns {
  const PelamarColumns._();

  static const String idPelamar = 'id_pelamar';
  static const String penggunaId = 'pengguna_id';
  static const String namaLengkap = 'nama_lengkap';
  static const String telepon = 'telepon';
  static const String biografi = 'biografi';
  static const String urlBerkasCv = 'url_berkas_cv';
  static const String dibuatPada = 'dibuat_pada';
  static const String diperbaruiPada = 'diperbarui_pada';
}

class PerusahaanColumns {
  const PerusahaanColumns._();

  static const String perusahaanId = 'perusahaan_id';
  static const String penggunaId = 'pengguna_id';
  static const String namaPerusahaan = 'nama_perusahaan';
  static const String emailPerusahaan = 'email_perusahaan';
  static const String telepon = 'telepon';
  static const String urlLogo = 'url_logo';
  static const String industri = 'industri';
  static const String alamat = 'alamat';
  static const String deskripsi = 'deskripsi';
  static const String urlDokumenLegalitas = 'url_dokumen_legalitas';
  static const String status = 'status';
  static const String dibuatPada = 'dibuat_pada';
  static const String diperbaruiPada = 'diperbarui_pada';
}

class LowonganColumns {
  const LowonganColumns._();

  static const String idLowongan = 'id_lowongan';
  static const String perusahaanId = 'perusahaan_id';
  static const String judul = 'judul';
  static const String deskripsi = 'deskripsi';
  static const String kualifikasi = 'kualifikasi';
  static const String jenisPekerjaan = 'jenis_pekerjaan';
  static const String lokasi = 'lokasi';
  static const String status = 'status';
  static const String dibuatPada = 'dibuat_pada';
  static const String diperbaruiPada = 'diperbarui_pada';
}

class LamaranColumns {
  const LamaranColumns._();

  static const String idLamaran = 'id_lamaran';
  static const String pelamarId = 'pelamar_id';
  static const String lowonganId = 'lowongan_id';
  static const String skorKecocokan = 'skor_kecocokan';
  static const String skorEvaluasi = 'skor_evaluasi';
  static const String status = 'status';
  static const String jadwalWawancara = 'jadwal_wawancara';
  static const String catatan = 'catatan';
  static const String waktuDiajukan = 'waktu_diajukan';
}

class PendidikanColumns {
  const PendidikanColumns._();

  static const String idPendidikan = 'id_pendidikan';
  static const String pelamarId = 'pelamar_id';
  static const String namaInstitusi = 'nama_institusi';
  static const String bidangStudi = 'bidang_studi';
  static const String gelar = 'gelar';
  static const String tahunMulai = 'tahun_mulai';
  static const String tahunSelesai = 'tahun_selesai';
}

class PengalamanColumns {
  const PengalamanColumns._();

  static const String idPengalaman = 'id_pengalaman';
  static const String pelamarId = 'pelamar_id';
  static const String namaPerusahaan = 'nama_perusahaan';
  static const String posisi = 'posisi';
  static const String tanggalMulai = 'tanggal_mulai';
  static const String tanggalSelesai = 'tanggal_selesai';
  static const String deskripsi = 'deskripsi';
}

class KeahlianColumns {
  const KeahlianColumns._();

  static const String idKeahlian = 'id_keahlian';
  static const String pelamarId = 'pelamar_id';
  static const String namaKeahlian = 'nama_keahlian';
}

class AuditLogColumns {
  const AuditLogColumns._();

  static const String idLog = 'id_log';
  static const String penggunaId = 'pengguna_id';
  static const String aksi = 'aksi';
  static const String objekTerubah = 'objek_terubah';
  static const String detail = 'detail';
  static const String waktu = 'waktu';
}

class NotifikasiColumns {
  const NotifikasiColumns._();

  static const String notifikasiId = 'notifikasi_id';
  static const String penggunaId = 'pengguna_id';
  static const String judul = 'judul';
  static const String pesan = 'pesan';
  static const String tipe = 'tipe';
  static const String lamaranId = 'lamaran_id';
  static const String sudahDibaca = 'sudah_dibaca';
  static const String dibuatPada = 'dibuat_pada';
}
