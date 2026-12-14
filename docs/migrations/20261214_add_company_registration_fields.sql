-- Migrasi KarierHub: Lengkapi kolom pendaftaran Perusahaan, persetujuan S&K,
-- dan bucket Supabase Storage untuk dokumen legalitas perusahaan.
-- Jalankan script ini di Supabase Dashboard -> SQL Editor (aman dijalankan berulang / idempoten).

-- 1. Tambah kolom email_perusahaan dan telepon pada tabel public.perusahaan
ALTER TABLE public.perusahaan
  ADD COLUMN IF NOT EXISTS email_perusahaan character varying,
  ADD COLUMN IF NOT EXISTS telepon character varying;

-- 2. Tambah kolom jejak persetujuan Syarat & Ketentuan pada tabel public.pengguna
ALTER TABLE public.pengguna
  ADD COLUMN IF NOT EXISTS setuju_syarat_pada timestamp with time zone;

-- 3. Buat bucket Storage 'dokumen_legalitas' (PDF, JPG, PNG maks. 5 MB)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'dokumen_legalitas',
  'dokumen_legalitas',
  true,
  5242880,
  ARRAY['application/pdf', 'image/jpeg', 'image/png']
)
ON CONFLICT (id) DO UPDATE
SET
  file_size_limit = EXCLUDED.file_size_limit,
  allowed_mime_types = EXCLUDED.allowed_mime_types;

-- 4. Kebijakan RLS Storage untuk bucket 'dokumen_legalitas'
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage'
      AND tablename = 'objects'
      AND policyname = 'HRD upload dokumen legalitas milik sendiri'
  ) THEN
    CREATE POLICY "HRD upload dokumen legalitas milik sendiri"
      ON storage.objects
      FOR INSERT
      TO authenticated
      WITH CHECK (
        bucket_id = 'dokumen_legalitas'
        AND (storage.foldername(name))[1] = auth.uid()::text
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage'
      AND tablename = 'objects'
      AND policyname = 'HRD update dokumen legalitas milik sendiri'
  ) THEN
    CREATE POLICY "HRD update dokumen legalitas milik sendiri"
      ON storage.objects
      FOR UPDATE
      TO authenticated
      USING (
        bucket_id = 'dokumen_legalitas'
        AND (storage.foldername(name))[1] = auth.uid()::text
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'storage'
      AND tablename = 'objects'
      AND policyname = 'Baca dokumen legalitas untuk HRD pemilik dan Super Admin'
  ) THEN
    CREATE POLICY "Baca dokumen legalitas untuk HRD pemilik dan Super Admin"
      ON storage.objects
      FOR SELECT
      TO authenticated
      USING (
        bucket_id = 'dokumen_legalitas'
        AND (
          (storage.foldername(name))[1] = auth.uid()::text
          OR public.get_my_role() = 'super_admin'
        )
      );
  END IF;
END $$;
