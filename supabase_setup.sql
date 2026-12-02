-- 1) Supabase Dashboard > SQL Editor मध्ये हा SQL चालवा.
-- 2) Authentication > Users मध्ये Admin user तयार केल्यानंतर त्याचा UUID खाली INSERT मध्ये भरा.

create table if not exists public.invitation (
  id integer primary key check (id = 1),
  content jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.invitation enable row level security;

drop policy if exists "Public can read invitation" on public.invitation;
create policy "Public can read invitation"
on public.invitation for select
to anon, authenticated
using (true);

create table if not exists public.invitation_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.invitation_admins enable row level security;

drop policy if exists "Admin can read own admin row" on public.invitation_admins;
create policy "Admin can read own admin row"
on public.invitation_admins for select to authenticated
using (auth.uid() = user_id);

create or replace function public.is_invitation_admin()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists(select 1 from public.invitation_admins where user_id = auth.uid());
$$;

drop policy if exists "Only admin can insert invitation" on public.invitation;
create policy "Only admin can insert invitation"
on public.invitation for insert to authenticated
with check (public.is_invitation_admin());

drop policy if exists "Only admin can update invitation" on public.invitation;
create policy "Only admin can update invitation"
on public.invitation for update to authenticated
using (public.is_invitation_admin())
with check (public.is_invitation_admin());

insert into public.invitation (id, content)
values (1, '{
  "bride":"चि.सौ.का. आश्विनी",
  "groom":"चि. आण्णासाहेब",
  "brideFamily":"वधूपक्ष: श्री. खंडोजी भोसले",
  "groomFamily":"वरपक्ष: श्री. व सौ. सिंधू भास्कर कदम",
  "date":"2026-12-09",
  "time":"दुपारी १२:३० वा.",
  "venue":"आशिव",
  "address":"मु.पो. आशिव, ता. औसा, जि. लातूर",
  "mapUrl":"https://maps.app.goo.gl/S9h6z1faX9vshyoW9",
  "intro":"आपण सहकुटुंब उपस्थित राहून वधू-वरांना शुभाशीर्वाद द्यावेत, ही नम्र विनंती.",
  "hosts":"श्री. भास्कर बाबुराव कदम • सौ. सिंधू भास्कर कदम • श्री. पद्माकर भास्कर कदम • सौ. ऐश्वर्या पद्माकर कदम",
  "otherEvent":"७ डिसेंबर २०२६ • स्वगृही आशिव, ता. औसा, जि. लातूर",
  "footer":"आपली उपस्थिती हीच आमच्यासाठी आनंदाची भेट!"
}'::jsonb)
on conflict (id) do nothing;

-- Storage bucket: public photos/audio can be viewed by everyone.
insert into storage.buckets (id, name, public)
values ('patrika-assets', 'patrika-assets', true)
on conflict (id) do update set public = true;

drop policy if exists "Public can view invitation assets" on storage.objects;
create policy "Public can view invitation assets"
on storage.objects for select to anon, authenticated
using (bucket_id = 'patrika-assets');

drop policy if exists "Admin can upload invitation assets" on storage.objects;
create policy "Admin can upload invitation assets"
on storage.objects for insert to authenticated
with check (bucket_id = 'patrika-assets' and public.is_invitation_admin());

drop policy if exists "Admin can update invitation assets" on storage.objects;
create policy "Admin can update invitation assets"
on storage.objects for update to authenticated
using (bucket_id = 'patrika-assets' and public.is_invitation_admin())
with check (bucket_id = 'patrika-assets' and public.is_invitation_admin());

drop policy if exists "Admin can delete invitation assets" on storage.objects;
create policy "Admin can delete invitation assets"
on storage.objects for delete to authenticated
using (bucket_id = 'patrika-assets' and public.is_invitation_admin());

-- Admin UUID नोंद: खालील YOUR_ADMIN_USER_UUID बदला आणि मग ही ओळ चालवा.
-- insert into public.invitation_admins(user_id) values ('YOUR_ADMIN_USER_UUID');
