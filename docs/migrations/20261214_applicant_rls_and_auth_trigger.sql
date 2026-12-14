-- =============================================================================
-- KarierHub — Kebijakan RLS Pelamar/Pengguna & Trigger Auto-Create auth.users
-- Jalankan seluruh blok ini di Supabase Dashboard -> SQL Editor.
-- Idempoten (aman dijalankan berulang kali).
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Helper Functions RLS (SECURITY DEFINER agar tidak memicu rekursi RLS)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_my_role()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT peran::text
  FROM public.pengguna
  WHERE pengguna_id = auth.uid()
  LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.get_my_pelamar_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT id_pelamar
  FROM public.pelamar
  WHERE pengguna_id = auth.uid()
  LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.get_my_perusahaan_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT perusahaan_id
  FROM public.perusahaan
  WHERE pengguna_id = auth.uid()
  LIMIT 1;
$$;

-- -----------------------------------------------------------------------------
-- 2. Trigger on_auth_user_created pada auth.users
--    Otomatis membuat baris dasar di public.pengguna saat registrasi Email
--    maupun Google OAuth (pengaman tambahan agar RLS tidak pernah gagal).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_raw_role text;
  v_role public.peran_pengguna;
  v_full_name text;
BEGIN
  v_raw_role := lower(coalesce(NEW.raw_user_meta_data ->> 'peran', 'pelamar'));
  IF v_raw_role = 'hrd' THEN
    v_role := 'hrd'::public.peran_pengguna;
  ELSE
    -- Jangan pernah izinkan auto-assign super_admin dari client metadata
    v_role := 'pelamar'::public.peran_pengguna;
  END IF;

  v_full_name := nullif(
    trim(
      coalesce(
        NEW.raw_user_meta_data ->> 'nama_lengkap',
        NEW.raw_user_meta_data ->> 'full_name',
        NEW.raw_user_meta_data ->> 'name',
        split_part(coalesce(NEW.email, ''), '@', 1)
      )
    ),
    ''
  );

  INSERT INTO public.pengguna (
    pengguna_id,
    nama_lengkap,
    email,
    peran,
    status_aktif
  )
  VALUES (
    NEW.id,
    coalesce(v_full_name, 'Pengguna KarierHub'),
    coalesce(NEW.email, ''),
    v_role,
    true
  )
  ON CONFLICT (pengguna_id) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_auth_user();

-- Backfill: pastikan akun auth.users yang sudah terlanjur login Google
-- tetapi belum punya baris di public.pengguna langsung dibuatkan sekarang.
INSERT INTO public.pengguna (pengguna_id, nama_lengkap, email, peran, status_aktif)
SELECT
  u.id,
  coalesce(
    nullif(trim(coalesce(
      u.raw_user_meta_data ->> 'nama_lengkap',
      u.raw_user_meta_data ->> 'full_name',
      u.raw_user_meta_data ->> 'name',
      split_part(coalesce(u.email, ''), '@', 1)
    )), ''),
    'Pengguna KarierHub'
  ),
  coalesce(u.email, ''),
  CASE
    WHEN lower(coalesce(u.raw_user_meta_data ->> 'peran', '')) = 'hrd'
      THEN 'hrd'::public.peran_pengguna
    ELSE 'pelamar'::public.peran_pengguna
  END,
  true
FROM auth.users u
LEFT JOIN public.pengguna p ON p.pengguna_id = u.id
WHERE p.pengguna_id IS NULL
ON CONFLICT (pengguna_id) DO NOTHING;

-- -----------------------------------------------------------------------------
-- 3. RLS Policy: public.pengguna
-- -----------------------------------------------------------------------------
ALTER TABLE public.pengguna ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "pengguna_select_own_or_admin" ON public.pengguna;
CREATE POLICY "pengguna_select_own_or_admin"
  ON public.pengguna
  FOR SELECT
  TO authenticated
  USING (
    pengguna_id = auth.uid()
    OR public.get_my_role() = 'super_admin'
  );

DROP POLICY IF EXISTS "pengguna_insert_own" ON public.pengguna;
CREATE POLICY "pengguna_insert_own"
  ON public.pengguna
  FOR INSERT
  TO authenticated
  WITH CHECK (
    pengguna_id = auth.uid()
    AND peran::text IN ('pelamar', 'hrd')
  );

DROP POLICY IF EXISTS "pengguna_update_own_or_admin" ON public.pengguna;
CREATE POLICY "pengguna_update_own_or_admin"
  ON public.pengguna
  FOR UPDATE
  TO authenticated
  USING (
    pengguna_id = auth.uid()
    OR public.get_my_role() = 'super_admin'
  )
  WITH CHECK (
    (pengguna_id = auth.uid() AND peran::text IN ('pelamar', 'hrd'))
    OR public.get_my_role() = 'super_admin'
  );

-- -----------------------------------------------------------------------------
-- 4. RLS Policy: public.pelamar
-- -----------------------------------------------------------------------------
ALTER TABLE public.pelamar ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "pelamar_select_own_or_staff" ON public.pelamar;
CREATE POLICY "pelamar_select_own_or_staff"
  ON public.pelamar
  FOR SELECT
  TO authenticated
  USING (
    pengguna_id = auth.uid()
    OR public.get_my_role() IN ('hrd', 'super_admin')
  );

DROP POLICY IF EXISTS "pelamar_insert_own" ON public.pelamar;
CREATE POLICY "pelamar_insert_own"
  ON public.pelamar
  FOR INSERT
  TO authenticated
  WITH CHECK (pengguna_id = auth.uid());

DROP POLICY IF EXISTS "pelamar_update_own" ON public.pelamar;
CREATE POLICY "pelamar_update_own"
  ON public.pelamar
  FOR UPDATE
  TO authenticated
  USING (pengguna_id = auth.uid())
  WITH CHECK (pengguna_id = auth.uid());

-- -----------------------------------------------------------------------------
-- 5. RLS Policy: Tabel Detail Profil Pelamar
--    (pendidikan_pelamar, pengalaman_pelamar, keahlian_pelamar)
-- -----------------------------------------------------------------------------
ALTER TABLE public.pendidikan_pelamar ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "pendidikan_select_own_or_staff" ON public.pendidikan_pelamar;
CREATE POLICY "pendidikan_select_own_or_staff"
  ON public.pendidikan_pelamar
  FOR SELECT
  TO authenticated
  USING (
    pelamar_id = public.get_my_pelamar_id()
    OR public.get_my_role() IN ('hrd', 'super_admin')
  );

DROP POLICY IF EXISTS "pendidikan_insert_own" ON public.pendidikan_pelamar;
CREATE POLICY "pendidikan_insert_own"
  ON public.pendidikan_pelamar
  FOR INSERT
  TO authenticated
  WITH CHECK (pelamar_id = public.get_my_pelamar_id());

DROP POLICY IF EXISTS "pendidikan_update_own" ON public.pendidikan_pelamar;
CREATE POLICY "pendidikan_update_own"
  ON public.pendidikan_pelamar
  FOR UPDATE
  TO authenticated
  USING (pelamar_id = public.get_my_pelamar_id())
  WITH CHECK (pelamar_id = public.get_my_pelamar_id());

DROP POLICY IF EXISTS "pendidikan_delete_own" ON public.pendidikan_pelamar;
CREATE POLICY "pendidikan_delete_own"
  ON public.pendidikan_pelamar
  FOR DELETE
  TO authenticated
  USING (pelamar_id = public.get_my_pelamar_id());

ALTER TABLE public.pengalaman_pelamar ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "pengalaman_select_own_or_staff" ON public.pengalaman_pelamar;
CREATE POLICY "pengalaman_select_own_or_staff"
  ON public.pengalaman_pelamar
  FOR SELECT
  TO authenticated
  USING (
    pelamar_id = public.get_my_pelamar_id()
    OR public.get_my_role() IN ('hrd', 'super_admin')
  );

DROP POLICY IF EXISTS "pengalaman_insert_own" ON public.pengalaman_pelamar;
CREATE POLICY "pengalaman_insert_own"
  ON public.pengalaman_pelamar
  FOR INSERT
  TO authenticated
  WITH CHECK (pelamar_id = public.get_my_pelamar_id());

DROP POLICY IF EXISTS "pengalaman_update_own" ON public.pengalaman_pelamar;
CREATE POLICY "pengalaman_update_own"
  ON public.pengalaman_pelamar
  FOR UPDATE
  TO authenticated
  USING (pelamar_id = public.get_my_pelamar_id())
  WITH CHECK (pelamar_id = public.get_my_pelamar_id());

DROP POLICY IF EXISTS "pengalaman_delete_own" ON public.pengalaman_pelamar;
CREATE POLICY "pengalaman_delete_own"
  ON public.pengalaman_pelamar
  FOR DELETE
  TO authenticated
  USING (pelamar_id = public.get_my_pelamar_id());

ALTER TABLE public.keahlian_pelamar ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "keahlian_select_own_or_staff" ON public.keahlian_pelamar;
CREATE POLICY "keahlian_select_own_or_staff"
  ON public.keahlian_pelamar
  FOR SELECT
  TO authenticated
  USING (
    pelamar_id = public.get_my_pelamar_id()
    OR public.get_my_role() IN ('hrd', 'super_admin')
  );

DROP POLICY IF EXISTS "keahlian_insert_own" ON public.keahlian_pelamar;
CREATE POLICY "keahlian_insert_own"
  ON public.keahlian_pelamar
  FOR INSERT
  TO authenticated
  WITH CHECK (pelamar_id = public.get_my_pelamar_id());

DROP POLICY IF EXISTS "keahlian_update_own" ON public.keahlian_pelamar;
CREATE POLICY "keahlian_update_own"
  ON public.keahlian_pelamar
  FOR UPDATE
  TO authenticated
  USING (pelamar_id = public.get_my_pelamar_id())
  WITH CHECK (pelamar_id = public.get_my_pelamar_id());

DROP POLICY IF EXISTS "keahlian_delete_own" ON public.keahlian_pelamar;
CREATE POLICY "keahlian_delete_own"
  ON public.keahlian_pelamar
  FOR DELETE
  TO authenticated
  USING (pelamar_id = public.get_my_pelamar_id());

-- -----------------------------------------------------------------------------
-- 6. RLS Policy: public.lamaran (Riwayat Lamaran, Melamar, & Tarik Lamaran)
-- -----------------------------------------------------------------------------
ALTER TABLE public.lamaran ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "lamaran_select_own_or_company_or_admin" ON public.lamaran;
CREATE POLICY "lamaran_select_own_or_company_or_admin"
  ON public.lamaran
  FOR SELECT
  TO authenticated
  USING (
    pelamar_id = public.get_my_pelamar_id()
    OR lowongan_id IN (
      SELECT id_lowongan
      FROM public.lowongan_pekerjaan
      WHERE perusahaan_id = public.get_my_perusahaan_id()
    )
    OR public.get_my_role() = 'super_admin'
  );

DROP POLICY IF EXISTS "lamaran_insert_own" ON public.lamaran;
CREATE POLICY "lamaran_insert_own"
  ON public.lamaran
  FOR INSERT
  TO authenticated
  WITH CHECK (pelamar_id = public.get_my_pelamar_id());

DROP POLICY IF EXISTS "lamaran_update_own_or_company_or_admin" ON public.lamaran;
CREATE POLICY "lamaran_update_own_or_company_or_admin"
  ON public.lamaran
  FOR UPDATE
  TO authenticated
  USING (
    pelamar_id = public.get_my_pelamar_id()
    OR lowongan_id IN (
      SELECT id_lowongan
      FROM public.lowongan_pekerjaan
      WHERE perusahaan_id = public.get_my_perusahaan_id()
    )
    OR public.get_my_role() = 'super_admin'
  )
  WITH CHECK (
    pelamar_id = public.get_my_pelamar_id()
    OR lowongan_id IN (
      SELECT id_lowongan
      FROM public.lowongan_pekerjaan
      WHERE perusahaan_id = public.get_my_perusahaan_id()
    )
    OR public.get_my_role() = 'super_admin'
  );

DROP POLICY IF EXISTS "lamaran_delete_own_submitted" ON public.lamaran;
CREATE POLICY "lamaran_delete_own_submitted"
  ON public.lamaran
  FOR DELETE
  TO authenticated
  USING (
    pelamar_id = public.get_my_pelamar_id()
    AND status::text = 'diajukan'
  );

-- -----------------------------------------------------------------------------
-- 7. RLS Policy: Storage bucket cv_pelamar (Unggah & Baca CV PDF)
-- -----------------------------------------------------------------------------
DROP POLICY IF EXISTS "cv_pelamar_insert_own" ON storage.objects;
CREATE POLICY "cv_pelamar_insert_own"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'cv_pelamar'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "cv_pelamar_update_own" ON storage.objects;
CREATE POLICY "cv_pelamar_update_own"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'cv_pelamar'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "cv_pelamar_select_authenticated" ON storage.objects;
CREATE POLICY "cv_pelamar_select_authenticated"
  ON storage.objects
  FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'cv_pelamar'
    AND (
      (storage.foldername(name))[1] = auth.uid()::text
      OR public.get_my_role() IN ('hrd', 'super_admin')
    )
  );
