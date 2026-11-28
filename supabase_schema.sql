-- ==============================================================
-- Schema Database Aplikasi MOMent Laundry (Supabase / PostgreSQL)
-- Sesuai database-schema.md & requirements.md terbaru
-- ==============================================================

-- 1. users (Terhubung dengan auth.users)
create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  role text not null default 'KASIR' check (role in ('ADMIN', 'KASIR')),
  created_at timestamptz default timezone('utc'::text, now()) not null
);

-- 2. customers
create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  phone text not null unique,
  address text,
  created_at timestamptz default timezone('utc'::text, now()) not null
);

-- 3. services
create table if not exists public.services (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  unit_type text not null check (unit_type in ('KILOAN', 'SATUAN', 'METER')),
  price numeric not null default 0,
  duration integer not null default 2,
  duration_unit text not null default 'HARI' check (duration_unit in ('HARI', 'JAM')),
  description text,
  created_at timestamptz default timezone('utc'::text, now()) not null
);

-- 4. payment_methods
create table if not exists public.payment_methods (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null default 'NON_CASH' check (category in ('CASH', 'NON_CASH')),
  description text,
  is_active boolean not null default true,
  created_at timestamptz default timezone('utc'::text, now()) not null
);

-- 5. transactions
create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  invoice_number text not null unique,
  user_id uuid not null references public.users(id) on delete restrict,
  customer_id uuid not null references public.customers(id) on delete restrict,
  total_amount numeric not null default 0,
  payment_status text not null default 'BELUM' check (payment_status in ('LUNAS', 'BELUM')),
  order_status text not null default 'ANTREAN' check (order_status in ('ANTREAN', 'DIPROSES', 'SIAP AMBIL', 'SIAP_AMBIL', 'SELESAI', 'DIAMBIL', 'BATAL')),
  payment_method text,
  paid_at timestamptz,
  notes text,
  est_completed_at timestamptz,
  created_at timestamptz default timezone('utc'::text, now()) not null
);

-- 6. transaction_items (Rincian multi-layanan per pesanan)
create table if not exists public.transaction_items (
  id uuid primary key default gen_random_uuid(),
  transaction_id uuid not null references public.transactions(id) on delete cascade,
  service_id uuid not null references public.services(id) on delete restrict,
  unit_price numeric not null default 0,
  quantity numeric not null default 1,
  subtotal numeric not null default 0
);

-- 7. expenses (Pencatatan pengeluaran operasional outlet)
create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  description text not null,
  amount numeric not null default 0,
  expense_date date not null default current_date,
  user_id uuid not null references public.users(id) on delete restrict,
  created_at timestamptz default timezone('utc'::text, now()) not null
);

-- ==============================================================
-- Row Level Security (RLS) & Policies
-- ==============================================================
alter table public.users enable row level security;
alter table public.customers enable row level security;
alter table public.services enable row level security;
alter table public.payment_methods enable row level security;
alter table public.transactions enable row level security;
alter table public.transaction_items enable row level security;
alter table public.expenses enable row level security;

-- Helper Function: is_admin() untuk verifikasi otorisasi Owner
create or replace function public.is_admin()
returns boolean
language sql
security definer
stable
set search_path = ''
as $$
  select exists (
    select 1 from public.users
    where id = auth.uid() and role = 'ADMIN'
  );
$$;

grant execute on function public.is_admin() to authenticated;

-- Policies for Authenticated Users (Strict Role-Based RLS)
create policy "Allow authenticated users read basic profiles" on public.users for select to authenticated using (true);
create policy "Allow users update own profile" on public.users for update to authenticated using (auth.uid() = id or public.is_admin()) with check (is_admin() or ((auth.uid() = id) and (role = 'KASIR')));
create policy "Allow insert on registration" on public.users for insert with check (auth.uid() = id);

create policy "Allow authenticated customers full access" on public.customers for all to authenticated using (true) with check (true);

create policy "Allow authenticated users read services" on public.services for select to authenticated using (true);
create policy "Allow admin manage services" on public.services for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Allow authenticated users read payment_methods" on public.payment_methods for select to authenticated using (true);
create policy "Allow admin manage payment_methods" on public.payment_methods for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Allow authenticated read transactions" on public.transactions for select to authenticated using (true);
create policy "Allow authenticated insert transactions" on public.transactions for insert to authenticated with check (true);
create policy "Allow authenticated update transactions" on public.transactions for update to authenticated using (true) with check (true);
create policy "Allow admin delete transactions" on public.transactions for delete to authenticated using (public.is_admin());

create policy "Allow authenticated read transaction_items" on public.transaction_items for select to authenticated using (true);
create policy "Allow authenticated insert transaction_items" on public.transaction_items for insert to authenticated with check (true);
create policy "Allow authenticated update transaction_items" on public.transaction_items for update to authenticated using (true) with check (true);
create policy "Allow admin delete transaction_items" on public.transaction_items for delete to authenticated using (public.is_admin());

create policy "Allow admin full access on expenses" on public.expenses for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- ==============================================================
-- Data Awal / Seed Layanan Laundry
-- ==============================================================
insert into public.services (name, unit_type, price, duration, duration_unit, description)
values 
  ('Cuci Komplit Reguler (Cuci + Kering + Setrika)', 'KILOAN', 7000, 2, 'HARI', 'Pencucian reguler bersih, wangi, dan rapi'),
  ('Cuci Kering Lipat', 'KILOAN', 5000, 1, 'HARI', 'Cuci kering lipat tanpa setrika'),
  ('Setrika Saja', 'KILOAN', 4000, 1, 'HARI', 'Setrika rapi licin dengan pewangi premium'),
  ('Super Express (Selesai Hari Ini)', 'KILOAN', 12000, 6, 'JAM', 'Proses kilat 6 jam selesai'),
  ('Bed Cover Besar', 'SATUAN', 25000, 3, 'HARI', 'Cuci bersih higienis bed cover ukuran besar'),
  ('Bed Cover Sedang / Kecil', 'SATUAN', 20000, 2, 'HARI', 'Cuci bersih higienis bed cover ukuran sedang'),
  ('Selimut Tebal', 'SATUAN', 15000, 2, 'HARI', 'Cuci bersih selimut tebal wangi'),
  ('Gorden Tebal (per meter)', 'METER', 10000, 3, 'HARI', 'Cuci gorden meteran bersih bebas debu')
on conflict do nothing;

-- ==============================================================
-- Data Awal / Seed Metode Pembayaran
-- ==============================================================
insert into public.payment_methods (name, category, description, is_active)
values
  ('Tunai', 'CASH', 'Pembayaran uang tunai fisik di kasir', true),
  ('QRIS', 'NON_CASH', 'Scan QRIS semua e-wallet & m-banking', true),
  ('Transfer Bank', 'NON_CASH', 'Transfer rekening bank outlet', true)
on conflict do nothing;

-- ==============================================================
-- Function: Check Registered Admin (Initial Setup Wizard)
-- ==============================================================
create or replace function public.has_registered_admin()
returns boolean
language sql
security definer
as $$
  select exists (select 1 from public.users where role = 'ADMIN');
$$;

grant execute on function public.has_registered_admin() to anon, authenticated;

-- ==============================================================
-- Function: Get Registered Admin Email (Owner Password Recovery)
-- ==============================================================
create or replace function public.get_registered_admin_email()
returns text
language sql
security definer
set search_path = public, auth
as $$
  select au.email::text
  from auth.users au
  inner join public.users pu on pu.id = au.id
  where pu.role = 'ADMIN'
  limit 1;
$$;

grant execute on function public.get_registered_admin_email() to anon, authenticated;

-- ==============================================================
-- Function: Admin Set Password & Cashier Provisioning
-- ==============================================================
create or replace function public.admin_set_user_password(target_email text, new_password text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  is_admin boolean;
begin
  select exists (
    select 1 from public.users where id = auth.uid() and role = 'ADMIN'
  ) into is_admin;

  if not is_admin then
    raise exception 'Hanya Admin yang berhak mengubah password!';
  end if;

  update auth.users
  set encrypted_password = extensions.crypt(new_password, extensions.gen_salt('bf')),
      updated_at = now()
  where email = target_email;

  return true;
end;
$$;

create or replace function public.admin_ensure_cashier_account(
  cashier_email text default 'kasir@momentlaundry.com',
  cashier_password text default 'kasir123',
  cashier_name text default 'Petugas Kasir'
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  is_admin boolean;
  target_id uuid;
begin
  select exists (
    select 1 from public.users where id = auth.uid() and role = 'ADMIN'
  ) into is_admin;

  if not is_admin then
    raise exception 'Hanya Admin yang berhak membuat atau mengatur akun kasir!';
  end if;

  select id into target_id from auth.users where email = cashier_email;

  if target_id is null then
    target_id := gen_random_uuid();
    insert into auth.users (
      id,
      instance_id,
      aud,
      role,
      email,
      encrypted_password,
      email_confirmed_at,
      raw_app_meta_data,
      raw_user_meta_data,
      created_at,
      updated_at,
      confirmation_token,
      recovery_token,
      email_change,
      email_change_token_new,
      email_change_token_current,
      phone_change,
      phone_change_token,
      reauthentication_token
    ) values (
      target_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      cashier_email,
      extensions.crypt(cashier_password, extensions.gen_salt('bf')),
      now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object('full_name', cashier_name),
      now(),
      now(),
      '',
      '',
      '',
      '',
      '',
      '',
      '',
      ''
    );
  else
    update auth.users
    set encrypted_password = extensions.crypt(cashier_password, extensions.gen_salt('bf')),
        confirmation_token = coalesce(confirmation_token, ''),
        recovery_token = coalesce(recovery_token, ''),
        email_change = coalesce(email_change, ''),
        email_change_token_new = coalesce(email_change_token_new, ''),
        updated_at = now()
    where id = target_id;
  end if;

  insert into public.users (id, full_name, role, created_at)
  values (target_id, cashier_name, 'KASIR', now())
  on conflict (id) do update
  set role = 'KASIR', full_name = cashier_name;

  return true;
end;
$$;

-- Helper Functions: Anti-Fraud Owner PIN Verification & Update with SHA-256
create or replace function public.update_owner_pin(new_pin text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.users
    where id = auth.uid() and role = 'ADMIN'
  ) then
    raise exception 'Hanya Admin/Owner yang berhak mengubah PIN Otorisasi!';
  end if;

  update public.users
  set owner_pin = encode(extensions.digest(new_pin, 'sha256'), 'hex')
  where role = 'ADMIN';

  return true;
end;
$$;

create or replace function public.verify_owner_pin(input_pin text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  return exists (
    select 1 from public.users
    where role = 'ADMIN'
      and (
        owner_pin = encode(extensions.digest(input_pin, 'sha256'), 'hex')
        or owner_pin = input_pin
      )
  );
end;
$$;

create or replace function public.verify_owner_pin_status(input_pin text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.users
    where role = 'ADMIN'
      and nullif(trim(owner_pin), '') is not null
  ) then
    return 'NOT_SET';
  end if;

  if exists (
    select 1 from public.users
    where role = 'ADMIN'
      and (
        owner_pin = encode(extensions.digest(input_pin, 'sha256'), 'hex')
        or owner_pin = input_pin
      )
  ) then
    return 'VALID';
  end if;

  return 'INVALID';
end;
$$;

revoke all on function public.verify_owner_pin_status(text) from public;
revoke all on function public.verify_owner_pin_status(text) from anon;
grant execute on function public.verify_owner_pin_status(text) to authenticated, service_role;
