-- =====================================================================
-- Bacakala - Fungsi dan Storage tambahan (Week 13)
-- Menyalin objek yang sudah ada di database asli tetapi belum ada di
-- repository (dibuat langsung lewat dashboard oleh anggota lain), lalu
-- memperketat hak eksekusi fungsi. Aman dijalankan ulang.
-- Jalankan setelah 01 sampai 04.
-- =====================================================================

-- 1. Fungsi Klub Baca: ubah, hapus, keluar, hapus postingan -------------
create or replace function public.update_club(
  p_club_id uuid, p_nama text, p_deskripsi text, p_judul_buku text, p_target_selesai date)
returns public.clubs
language plpgsql
security definer set search_path = public
as $$
declare
  v_club public.clubs;
begin
  if not exists (select 1 from public.clubs where id = p_club_id and owner_id = auth.uid()) then
    raise exception 'BUKAN_OWNER';
  end if;
  if coalesce(trim(p_nama), '') = '' or coalesce(trim(p_judul_buku), '') = '' then
    raise exception 'DATA_TIDAK_LENGKAP';
  end if;

  update public.clubs
  set nama = trim(p_nama),
      deskripsi = trim(p_deskripsi),
      judul_buku = trim(p_judul_buku),
      target_selesai = p_target_selesai
  where id = p_club_id
  returning * into v_club;

  return v_club;
end;
$$;

create or replace function public.delete_club(p_club_id uuid)
returns void
language plpgsql
security definer set search_path = public
as $$
begin
  if not exists (select 1 from public.clubs where id = p_club_id and owner_id = auth.uid()) then
    raise exception 'BUKAN_OWNER';
  end if;

  delete from public.club_posts where club_id = p_club_id;
  delete from public.club_members where club_id = p_club_id;
  delete from public.clubs where id = p_club_id;
end;
$$;

create or replace function public.leave_club(p_club_id uuid)
returns void
language plpgsql
security definer set search_path = public
as $$
begin
  if exists (select 1 from public.clubs where id = p_club_id and owner_id = auth.uid()) then
    raise exception 'OWNER_TIDAK_BISA_KELUAR';
  end if;

  delete from public.club_members
  where club_id = p_club_id and user_id = auth.uid();
end;
$$;

-- Penulis boleh menghapus postingannya; owner klub boleh menghapus postingan siapa pun di klubnya
create or replace function public.delete_club_post(p_post_id uuid)
returns void
language plpgsql
security definer set search_path = public
as $$
begin
  delete from public.club_posts cp
  where cp.id = p_post_id
    and (
      cp.user_id = auth.uid()
      or exists (
        select 1 from public.clubs c
        where c.id = cp.club_id and c.owner_id = auth.uid()
      )
    );
end;
$$;

-- 2. Ringkasan Beranda: menit minggu ini, hari beruntun, hari aktif Sen-Min
--    (berjalan dengan hak pemanggil, jadi RLS tetap membatasi ke data sendiri)
create or replace function public.ringkasan_beranda(p_zona text default 'Asia/Jakarta')
returns table (menit_minggu_ini integer, beruntun integer, hari_aktif boolean[])
language plpgsql
stable
set search_path = public
as $$
declare
  v_hari_ini date := (now() at time zone p_zona)::date;
  v_senin    date := v_hari_ini - (extract(isodow from v_hari_ini)::int - 1);
  v_jangkar  date;
begin
  -- Total menit Senin s.d. hari ini
  select coalesce(sum(s.durasi_menit), 0)::int
    into menit_minggu_ini
    from reading_sessions s
   where s.user_id = auth.uid()
     and (s.waktu_mulai at time zone p_zona)::date between v_senin and v_hari_ini;

  -- Hari aktif Sen..Min (7 nilai)
  select array_agg(
           exists (
             select 1 from reading_sessions s
              where s.user_id = auth.uid()
                and (s.waktu_mulai at time zone p_zona)::date = v_senin + i
           ) order by i)
    into hari_aktif
    from generate_series(0, 6) as i;

  -- Jangkar beruntun: hari ini kalau ada sesi, kalau tidak kemarin
  select max(d) into v_jangkar
    from (select (s.waktu_mulai at time zone p_zona)::date as d
            from reading_sessions s
           where s.user_id = auth.uid()) x
   where d in (v_hari_ini, v_hari_ini - 1);

  if v_jangkar is null then
    beruntun := 0;
  else
    with hari as (
      select distinct (s.waktu_mulai at time zone p_zona)::date as d
        from reading_sessions s
       where s.user_id = auth.uid()
         and (s.waktu_mulai at time zone p_zona)::date <= v_jangkar
    ), urut as (
      select d,
             (v_jangkar - d) as jarak,
             row_number() over (order by d desc) - 1 as rn
        from hari
    )
    select count(*)::int into beruntun from urut where jarak = rn;
  end if;

  return next;
end;
$$;

-- 3. Storage: bucket note-photos (foto halaman pada catatan) -------------
--    Jika bucket sudah ada, pengaturannya tidak diubah.
insert into storage.buckets (id, name, public)
values ('note-photos', 'note-photos', true)
on conflict (id) do nothing;

drop policy if exists "note_photos_read"       on storage.objects;
drop policy if exists "note_photos_insert_own" on storage.objects;
drop policy if exists "note_photos_delete_own" on storage.objects;

create policy "note_photos_read" on storage.objects for select
  using (bucket_id = 'note-photos');
create policy "note_photos_insert_own" on storage.objects for insert to authenticated
  with check (bucket_id = 'note-photos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "note_photos_delete_own" on storage.objects for delete to authenticated
  using (bucket_id = 'note-photos' and (storage.foldername(name))[1] = auth.uid()::text);

-- 4. Hak eksekusi fungsi: hanya pengguna login yang boleh memanggil -----
--    (secara bawaan fungsi dapat dipanggil siapa pun, termasuk role anon)
revoke execute on function
  public.create_club(text, text, text, date),
  public.join_club(text),
  public.get_club_progress(uuid),
  public.update_club(uuid, text, text, text, date),
  public.delete_club(uuid),
  public.leave_club(uuid),
  public.delete_club_post(uuid),
  public.ringkasan_beranda(text),
  public.is_club_member(uuid)
from public, anon;

grant execute on function
  public.create_club(text, text, text, date),
  public.join_club(text),
  public.get_club_progress(uuid),
  public.update_club(uuid, text, text, text, date),
  public.delete_club(uuid),
  public.leave_club(uuid),
  public.delete_club_post(uuid),
  public.ringkasan_beranda(text),
  public.is_club_member(uuid)
to authenticated;

-- Fungsi trigger tidak perlu dipanggil dari aplikasi
revoke execute on function public.apply_reading_session(), public.handle_new_user()
from public, anon, authenticated;

notify pgrst, 'reload schema';
