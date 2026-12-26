-- Supabase Storage RLS lockdown for the `profile-photos` bucket.
-- Reads remain public so avatar URLs render directly in the app and stay under
-- Cloud Firestore's 500-character `photoUrl` limit.
-- Direct client writes/updates/deletes are disabled so all mutations must pass
-- through the `upload-profile-photo` Edge Function after Firebase ID token verification.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'profile-photos',
  'profile-photos',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set
  public = true,
  file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "Public read access for profile-photos" on storage.objects;
create policy "Public read access for profile-photos"
on storage.objects
for select
to public
using (bucket_id = 'profile-photos');

-- Remove any permissive client write/update/delete policies if present.
drop policy if exists "Allow authenticated uploads to profile-photos" on storage.objects;
drop policy if exists "Allow public uploads to profile-photos" on storage.objects;
drop policy if exists "Allow anon uploads to profile-photos" on storage.objects;
drop policy if exists "Allow authenticated updates to profile-photos" on storage.objects;
drop policy if exists "Allow authenticated deletes to profile-photos" on storage.objects;
