# Referensi Skema Database Supabase — KarierHub (`public`)

Dokumen ini menjadi acuan tunggal nama tabel dan nama kolom asli di Supabase untuk seluruh tahap pengembangan KarierHub.

## 1. `pengguna`
| Kolom | Tipe Data | Keterangan |
|---|---|---|
| `pengguna_id` | `uuid` | Primary Key / FK ke `auth.users.id` |
| `nama_lengkap` | `character varying` | Nama lengkap pengguna (disimpan saat registrasi & dipakai validasi pemulihan sandi) |
| `email` | `character varying` | Email pengguna |
| `peran` | `USER-DEFINED` | Enum peran (`pelamar`, `hrd`, `super_admin`) |
| `status_aktif` | `boolean` | Status aktif akun |
| `setuju_syarat_pada` | `timestamp with time zone` | Waktu pengguna menyetujui Syarat & Ketentuan dan Kebijakan Privasi |
| `dibuat_pada` | `timestamp with time zone` | Waktu dibuat |
| `diperbarui_pada` | `timestamp with time zone` | Waktu diperbarui |

## 2. `pelamar`
| Kolom | Tipe Data | Keterangan |
|---|---|---|
| `id_pelamar` | `uuid` | Primary Key |
| `pengguna_id` | `uuid` | FK ke `pengguna.pengguna_id` |
| `nama_lengkap` | `character varying` | Nama lengkap pelamar |
| `telepon` | `character varying` | Nomor HP / telepon pelamar |
| `biografi` | `text` | Ringkasan profil / bio |
| `url_berkas_cv` | `text` | URL berkas CV di Supabase Storage |
| `dibuat_pada` | `timestamp with time zone` | Waktu dibuat |
| `diperbarui_pada` | `timestamp with time zone` | Waktu diperbarui |

## 3. `perusahaan`
| Kolom | Tipe Data | Keterangan |
|---|---|---|
| `perusahaan_id` | `uuid` | Primary Key |
| `pengguna_id` | `uuid` | FK ke `pengguna.pengguna_id` |
| `nama_perusahaan` | `character varying` | Nama perusahaan tenant |
| `email_perusahaan` | `character varying` | Email resmi perusahaan |
| `telepon` | `character varying` | Nomor telepon perusahaan |
| `url_logo` | `text` | URL logo perusahaan |
| `industri` | `character varying` | Bidang industri |
| `alamat` | `text` | Alamat perusahaan |
| `deskripsi` | `text` | Deskripsi perusahaan |
| `url_dokumen_legalitas` | `text` | URL dokumen legalitas (bucket `dokumen_legalitas`) |
| `status` | `USER-DEFINED` (`status_perusahaan`) | Enum status verifikasi (`pending`, `approved`, dll.) |
| `dibuat_pada` | `timestamp with time zone` | Waktu dibuat |
| `diperbarui_pada` | `timestamp with time zone` | Waktu diperbarui |

> **Catatan RLS, Enum & RPC:**
> - Enum yang teridentifikasi: `peran_pengguna` (`pelamar`, `hrd`, `super_admin`), `status_perusahaan` (`pending`, `approved`, ...), `status_lowongan` (`aktif`, ...), `status_lamaran` (`diajukan`, ...).
> - Helper function RLS: `get_my_role()`, `get_my_perusahaan_id()`, `get_my_pelamar_id()`.
> - RPC Pemulihan Kata Sandi (KF-03): `cek_akun_pemulihan(p_nama_lengkap text, p_email text) RETURNS boolean` — memvalidasi kecocokan nama lengkap dan email terdaftar sebelum mengirim kode OTP pemulihan.
> - Tabel `pengguna` hanya mengizinkan `INSERT` (bukan `UPDATE`) untuk non-Super Admin saat registrasi (`pengguna_id = auth.uid()`), sehingga registrasi harus menggunakan `.insert()`, bukan `.upsert()`.

## 4. `lowongan_pekerjaan`
| Kolom | Tipe Data |
|---|---|
| `id_lowongan` | `uuid` |
| `perusahaan_id` | `uuid` |
| `judul` | `character varying` |
| `deskripsi` | `text` |
| `kualifikasi` | `text` |
| `jenis_pekerjaan` | `character varying` |
| `lokasi` | `character varying` |
| `status` | `USER-DEFINED` |
| `dibuat_pada` | `timestamp with time zone` |
| `diperbarui_pada` | `timestamp with time zone` |

## 5. `lamaran`
| Kolom | Tipe Data | Keterangan |
|---|---|---|
| `id_lamaran` | `uuid` | Primary Key |
| `pelamar_id` | `uuid` | FK ke `pelamar.id_pelamar` |
| `lowongan_id` | `uuid` | FK ke `lowongan_pekerjaan.id_lowongan` |
| `skor_kecocokan` | `numeric` | Skor kecocokan otomatis (opsional) |
| `skor_evaluasi` | `integer` | Skor evaluasi HRD terhadap kandidat (`0`–`100`) |
| `status` | `USER-DEFINED` | Enum `status_lamaran` (`diajukan`, `ditinjau`, `interview`, `diterima`, `ditolak`) |
| `jadwal_wawancara` | `timestamp with time zone` | Jadwal wawancara kandidat |
| `catatan` | `text` | Catatan evaluasi HRD |
| `waktu_diajukan` | `timestamp with time zone` | Waktu lamaran dikirim |

## 6. `keahlian_pelamar`
| Kolom | Tipe Data |
|---|---|
| `id_keahlian` | `uuid` |
| `pelamar_id` | `uuid` |
| `nama_keahlian` | `character varying` |

## 7. `pendidikan_pelamar`
| Kolom | Tipe Data |
|---|---|
| `id_pendidikan` | `uuid` |
| `pelamar_id` | `uuid` |
| `nama_institusi` | `character varying` |
| `bidang_studi` | `character varying` |
| `gelar` | `character varying` |
| `tahun_mulai` | `integer` |
| `tahun_selesai` | `integer` |

## 8. `pengalaman_pelamar`
| Kolom | Tipe Data |
|---|---|
| `id_pengalaman` | `uuid` |
| `pelamar_id` | `uuid` |
| `nama_perusahaan` | `character varying` |
| `posisi` | `character varying` |
| `tanggal_mulai` | `date` |
| `tanggal_selesai` | `date` |
| `deskripsi` | `text` |

## 9. `audit_logs`
| Kolom | Tipe Data |
|---|---|
| `id_log` | `uuid` |
| `pengguna_id` | `uuid` |
| `aksi` | `character varying` |
| `objek_terubah` | `character varying` |
| `detail` | `jsonb` |
| `waktu` | `timestamp with time zone` |

## 10. `notifikasi`
| Kolom | Tipe Data | Keterangan |
|---|---|---|
| `notifikasi_id` | `uuid` | Primary Key |
| `pengguna_id` | `uuid` | FK ke `pengguna.pengguna_id` (penerima notifikasi) |
| `judul` | `character varying` | Judul singkat notifikasi |
| `pesan` | `text` | Isi pesan notifikasi |
| `tipe` | `character varying` | Kategori/tipe notifikasi (mis. `status_lamaran`, `wawancara`, `sistem`) |
| `lamaran_id` | `uuid` | FK opsional ke `lamaran.id_lamaran` |
| `sudah_dibaca` | `boolean` | Penanda apakah notifikasi sudah dibaca (`false` default) |
| `dibuat_pada` | `timestamp with time zone` | Waktu notifikasi dibuat |
