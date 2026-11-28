-- Allow every server-verified site administrator to manage game cover objects.
-- The bucket remains public for direct image delivery; object management stays admin-only.
drop policy if exists "Game thumbnails admin insert" on storage.objects;
drop policy if exists "Game thumbnails site admin manage" on storage.objects;

create policy "Game thumbnails site admin manage"
on storage.objects
for all
to authenticated
using (
  bucket_id = 'game-thumbnails'
  and private.is_site_admin()
)
with check (
  bucket_id = 'game-thumbnails'
  and private.is_site_admin()
);
