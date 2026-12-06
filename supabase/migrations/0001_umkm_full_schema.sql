-- ============================================================
-- UMKM.ID — MASTER DATABASE SCHEMA
-- Supabase / PostgreSQL
-- Single-file baseline migration
--
-- IMPORTANT:
-- 1. Review this file against the existing project before running.
-- 2. Run first on a development/staging Supabase project.
-- 3. This schema does not configure payment-provider credentials,
--    courier credentials, external webhooks, or production secrets.
-- 4. Financial and wallet mutations must go through trusted server
--    functions; do not grant direct client writes to ledger tables.
-- ============================================================

begin;

create extension if not exists pgcrypto;
create extension if not exists citext;

create schema if not exists app_private;
revoke all on schema app_private from public, anon, authenticated;

-- ------------------------------------------------------------
-- 0. SHARED HELPERS
-- ------------------------------------------------------------

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- app_private.is_platform_staff() dipindah ke setelah user_roles dibuat
-- (language sql tervalidasi saat CREATE FUNCTION — tidak boleh maju ke tabel).

-- ------------------------------------------------------------
-- 1. IDENTITY
-- auth.users is managed by Supabase Auth.
-- ------------------------------------------------------------

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete restrict,
  full_name text,
  username citext unique,
  email citext,
  phone text,
  avatar_path text,
  date_of_birth date,
  account_status text not null default 'active'
    check (account_status in ('active','suspended','deactivated')),
  email_verified_at timestamptz,
  phone_verified_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_roles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  role text not null check (role in
    ('buyer','seller','admin','finance','trust','operations','advertiser')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (user_id, role)
);

-- Helper staff platform (dipindah dari bagian 0: butuh tabel user_roles ada dulu).
create or replace function app_private.is_platform_staff()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.user_roles ur
    where ur.user_id = (select auth.uid())
      and ur.role in ('admin', 'finance', 'trust', 'operations')
      and ur.is_active = true
  );
$$;

revoke all on function app_private.is_platform_staff() from public;
grant usage on schema app_private to authenticated;
grant execute on function app_private.is_platform_staff() to authenticated;

create table if not exists public.user_addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  label text not null default 'Rumah',
  recipient_name text not null,
  phone text not null,
  province_code text,
  province_name text,
  city_code text,
  city_name text,
  district_code text,
  district_name text,
  village_code text,
  village_name text,
  postal_code text,
  address_detail text not null,
  latitude numeric(10,7),
  longitude numeric(10,7),
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists uq_user_default_address
  on public.user_addresses(user_id) where is_default;

create table if not exists public.user_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  device_name text,
  device_fingerprint_hash text,
  ip_address inet,
  last_active_at timestamptz,
  revoked_at timestamptz,
  created_at timestamptz not null default now()
);

-- Profile bootstrap on Supabase Auth signup.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, email)
  values (
    new.id,
    nullif(new.raw_user_meta_data ->> 'full_name', ''),
    new.email
  )
  on conflict (id) do nothing;

  insert into public.user_roles (user_id, role)
  values (new.id, 'buyer')
  on conflict (user_id, role) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- ------------------------------------------------------------
-- 2. GEOGRAPHY MASTER DATA
-- Codes/names are populated from an authoritative Indonesian
-- administrative-area dataset; no fabricated seed data here.
-- ------------------------------------------------------------

create table if not exists public.provinces (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  is_active boolean not null default true
);

create table if not exists public.cities (
  id uuid primary key default gen_random_uuid(),
  province_id uuid not null references public.provinces(id) on delete restrict,
  code text not null unique,
  name text not null,
  city_type text check (city_type in ('kabupaten','kota')),
  is_active boolean not null default true
);

create table if not exists public.districts (
  id uuid primary key default gen_random_uuid(),
  city_id uuid not null references public.cities(id) on delete restrict,
  code text not null unique,
  name text not null,
  is_active boolean not null default true
);

create table if not exists public.villages (
  id uuid primary key default gen_random_uuid(),
  district_id uuid not null references public.districts(id) on delete restrict,
  code text not null unique,
  name text not null,
  postal_code text,
  is_active boolean not null default true
);

-- ------------------------------------------------------------
-- 3. STORES
-- ------------------------------------------------------------

create table if not exists public.stores (
  id uuid primary key default gen_random_uuid(),
  owner_user_id uuid not null unique references public.profiles(id) on delete restrict,
  store_name text not null,
  slug citext not null unique,
  description text,
  logo_path text,
  banner_path text,
  email citext,
  phone text,
  province_id uuid references public.provinces(id) on delete restrict,
  city_id uuid references public.cities(id) on delete restrict,
  district_id uuid references public.districts(id) on delete restrict,
  village_id uuid references public.villages(id) on delete restrict,
  postal_code text,
  address_detail text,
  latitude numeric(10,7),
  longitude numeric(10,7),
  store_status text not null default 'draft'
    check (store_status in ('draft','active','suspended','closed')),
  verification_status text not null default 'pending'
    check (verification_status in ('pending','verified','rejected')),
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (slug::text ~ '^[a-z0-9][a-z0-9-]{2,49}$')
);

create table if not exists public.store_settings (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null unique references public.stores(id) on delete restrict,
  currency text not null default 'IDR' check (currency = 'IDR'),
  timezone text not null default 'Asia/Jakarta',
  order_notification_enabled boolean not null default true,
  auto_accept_order boolean not null default false,
  show_stock boolean not null default true,
  allow_reviews boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.store_themes (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  description text,
  preview_image_path text,
  configuration jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.store_theme_assignments (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null unique references public.stores(id) on delete restrict,
  theme_id uuid not null references public.store_themes(id) on delete restrict,
  customization jsonb not null default '{}'::jsonb,
  published_at timestamptz,
  updated_at timestamptz not null default now()
);

create table if not exists public.store_domains (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete restrict,
  domain citext not null unique,
  verification_status text not null default 'pending'
    check (verification_status in ('pending','verified','rejected')),
  ssl_status text not null default 'pending'
    check (ssl_status in ('pending','active','failed')),
  is_primary boolean not null default false,
  verified_at timestamptz,
  created_at timestamptz not null default now()
);

create unique index if not exists uq_store_primary_domain
  on public.store_domains(store_id) where is_primary;

-- Reserved storefront slugs.
create table if not exists public.reserved_store_slugs (
  slug citext primary key,
  reason text
);

insert into public.reserved_store_slugs(slug, reason) values
 ('admin','System route'),('login','System route'),('register','System route'),
 ('dashboard','System route'),('api','System route'),('checkout','System route'),
 ('cart','System route'),('search','System route'),('help','System route')
on conflict do nothing;

create or replace function app_private.validate_store_slug()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if exists (
    select 1 from public.reserved_store_slugs r
    where r.slug = new.slug
  ) then
    raise exception 'Slug toko tidak tersedia';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_validate_store_slug on public.stores;
create trigger trg_validate_store_slug
before insert or update of slug on public.stores
for each row execute function app_private.validate_store_slug();

-- ------------------------------------------------------------
-- 4. CATALOG & INVENTORY
-- ------------------------------------------------------------

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references public.categories(id) on delete restrict,
  name text not null,
  slug text not null unique,
  description text,
  icon_path text,
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete restrict,
  category_id uuid references public.categories(id) on delete set null,
  name text not null,
  slug text not null,
  description text,
  sku text,
  product_type text not null default 'simple'
    check (product_type in ('simple','variable')),
  condition text not null default 'new'
    check (condition in ('new','used')),
  status text not null default 'draft'
    check (status in ('draft','active','inactive','archived')),
  moderation_status text not null default 'pending'
    check (moderation_status in ('pending','approved','rejected')),
  weight_gram integer not null default 0 check (weight_gram >= 0),
  length_cm numeric(10,2) check (length_cm >= 0),
  width_cm numeric(10,2) check (width_cm >= 0),
  height_cm numeric(10,2) check (height_cm >= 0),
  is_featured boolean not null default false,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (store_id, slug),
  check (slug ~ '^[a-z0-9][a-z0-9-]{0,99}$')
);

create unique index if not exists uq_products_store_sku
  on public.products(store_id, sku) where sku is not null;

create table if not exists public.product_images (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete restrict,
  storage_path text not null,
  alt_text text,
  sort_order integer not null default 0,
  is_primary boolean not null default false,
  created_at timestamptz not null default now()
);

create unique index if not exists uq_product_primary_image
  on public.product_images(product_id) where is_primary;

create table if not exists public.product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete restrict,
  variant_name text not null,
  sku text,
  price bigint not null check (price >= 0),
  compare_at_price bigint check (compare_at_price is null or compare_at_price >= 0),
  stock_quantity integer not null default 0 check (stock_quantity >= 0),
  reserved_quantity integer not null default 0 check (reserved_quantity >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (reserved_quantity <= stock_quantity)
);

create unique index if not exists uq_variant_sku
  on public.product_variants(sku) where sku is not null;

create table if not exists public.product_attributes (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  data_type text not null default 'text'
    check (data_type in ('text','number','boolean')),
  created_at timestamptz not null default now()
);

create table if not exists public.product_attribute_values (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete restrict,
  attribute_id uuid not null references public.product_attributes(id) on delete restrict,
  value text not null,
  unique (product_id, attribute_id)
);

create table if not exists public.inventory_movements (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete restrict,
  product_id uuid not null references public.products(id) on delete restrict,
  variant_id uuid references public.product_variants(id) on delete restrict,
  movement_type text not null check (movement_type in
    ('opening','sale','reservation','release','restock','adjustment','return')),
  quantity_change integer not null,
  reference_type text,
  reference_id uuid,
  notes text,
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- 5. MARKETPLACE, CART & CHECKOUT
-- ------------------------------------------------------------

create table if not exists public.product_favorites (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, product_id)
);

create table if not exists public.store_favorites (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  store_id uuid not null references public.stores(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, store_id)
);

create table if not exists public.search_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete set null,
  keyword text,
  category_id uuid references public.categories(id) on delete set null,
  city_id uuid references public.cities(id) on delete set null,
  result_count integer,
  created_at timestamptz not null default now()
);

create table if not exists public.carts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  status text not null default 'active'
    check (status in ('active','converted','abandoned')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists uq_user_active_cart
  on public.carts(user_id) where status = 'active';

create table if not exists public.cart_items (
  id uuid primary key default gen_random_uuid(),
  cart_id uuid not null references public.carts(id) on delete cascade,
  store_id uuid not null references public.stores(id) on delete restrict,
  product_id uuid not null references public.products(id) on delete restrict,
  variant_id uuid references public.product_variants(id) on delete restrict,
  quantity integer not null check (quantity > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.checkout_sessions (
  id uuid primary key default gen_random_uuid(),
  buyer_user_id uuid not null references public.profiles(id) on delete restrict,
  checkout_number text not null unique,
  status text not null default 'created'
    check (status in ('created','processing','completed','expired','cancelled')),
  subtotal bigint not null default 0 check (subtotal >= 0),
  discount_total bigint not null default 0 check (discount_total >= 0),
  shipping_total bigint not null default 0 check (shipping_total >= 0),
  grand_total bigint not null default 0 check (grand_total >= 0),
  expires_at timestamptz,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- 6. ORDERS
-- ------------------------------------------------------------

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique,
  checkout_session_id uuid references public.checkout_sessions(id) on delete restrict,
  buyer_user_id uuid not null references public.profiles(id) on delete restrict,
  store_id uuid not null references public.stores(id) on delete restrict,
  shipping_address_snapshot jsonb not null,
  subtotal bigint not null check (subtotal >= 0),
  discount_total bigint not null default 0 check (discount_total >= 0),
  shipping_cost bigint not null default 0 check (shipping_cost >= 0),
  grand_total bigint not null check (grand_total >= 0),
  order_status text not null default 'pending_payment'
    check (order_status in ('pending_payment','paid','processing','ready_to_ship',
      'shipped','delivered','completed','cancelled','refunded')),
  payment_status text not null default 'pending'
    check (payment_status in ('pending','processing','paid','failed','expired',
      'refunded','partially_refunded')),
  fulfillment_status text not null default 'unfulfilled'
    check (fulfillment_status in ('unfulfilled','awaiting_shipment','partially_shipped',
      'shipped','delivered','returned')),
  notes text,
  placed_at timestamptz not null default now(),
  completed_at timestamptz,
  cancelled_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.checkout_store_groups (
  id uuid primary key default gen_random_uuid(),
  checkout_session_id uuid not null references public.checkout_sessions(id) on delete restrict,
  store_id uuid not null references public.stores(id) on delete restrict,
  order_id uuid unique references public.orders(id) on delete restrict,
  subtotal bigint not null default 0 check (subtotal >= 0),
  shipping_cost bigint not null default 0 check (shipping_cost >= 0),
  total bigint not null default 0 check (total >= 0),
  created_at timestamptz not null default now(),
  unique (checkout_session_id, store_id)
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete restrict,
  product_id uuid references public.products(id) on delete set null,
  variant_id uuid references public.product_variants(id) on delete set null,
  product_name_snapshot text not null,
  sku_snapshot text,
  variant_snapshot jsonb not null default '{}'::jsonb,
  image_snapshot text,
  unit_price bigint not null check (unit_price >= 0),
  quantity integer not null check (quantity > 0),
  subtotal bigint not null check (subtotal >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.order_status_histories (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete restrict,
  previous_status text,
  new_status text not null,
  notes text,
  changed_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.order_cancellations (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders(id) on delete restrict,
  requested_by uuid not null references public.profiles(id) on delete restrict,
  reason text not null,
  status text not null default 'requested'
    check (status in ('requested','approved','rejected','completed')),
  approved_by uuid references public.profiles(id) on delete set null,
  resolution_notes text,
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);

-- ------------------------------------------------------------
-- 7. PAYMENT
-- ------------------------------------------------------------

create table if not exists public.payment_providers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  provider_code text not null unique,
  is_active boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete restrict,
  provider_id uuid references public.payment_providers(id) on delete restrict,
  payment_reference text not null unique,
  provider_transaction_id text,
  payment_method text,
  amount bigint not null check (amount >= 0),
  status text not null default 'pending'
    check (status in ('pending','processing','paid','failed','expired',
      'refunded','partially_refunded')),
  payment_url text,
  qr_payload_reference text,
  expires_at timestamptz,
  paid_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists uq_provider_transaction
  on public.payments(provider_id, provider_transaction_id)
  where provider_transaction_id is not null;

create table if not exists public.payment_events (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid references public.payments(id) on delete restrict,
  provider_id uuid not null references public.payment_providers(id) on delete restrict,
  event_id text not null,
  event_type text not null,
  payload jsonb not null,
  signature_valid boolean not null default false,
  processing_status text not null default 'received'
    check (processing_status in ('received','processing','processed','failed','ignored')),
  received_at timestamptz not null default now(),
  processed_at timestamptz,
  unique (provider_id, event_id)
);

create table if not exists public.payment_settlements (
  id uuid primary key default gen_random_uuid(),
  payment_id uuid not null references public.payments(id) on delete restrict,
  provider_id uuid not null references public.payment_providers(id) on delete restrict,
  gross_amount bigint not null check (gross_amount >= 0),
  fee_amount bigint not null default 0 check (fee_amount >= 0),
  net_amount bigint not null check (net_amount >= 0),
  settlement_reference text,
  settlement_status text not null default 'pending'
    check (settlement_status in ('pending','settled','failed','reversed')),
  settled_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.order_refunds (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete restrict,
  payment_id uuid not null references public.payments(id) on delete restrict,
  amount bigint not null check (amount > 0),
  reason text not null,
  status text not null default 'requested'
    check (status in ('requested','processing','succeeded','failed','rejected')),
  provider_refund_id text,
  processed_at timestamptz,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- 8. SHIPPING & FULFILLMENT
-- ------------------------------------------------------------

create table if not exists public.store_shipping_addresses (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete restrict,
  label text not null,
  recipient_name text not null,
  phone text not null,
  province_id uuid references public.provinces(id) on delete restrict,
  city_id uuid references public.cities(id) on delete restrict,
  district_id uuid references public.districts(id) on delete restrict,
  village_id uuid references public.villages(id) on delete restrict,
  postal_code text,
  address_detail text not null,
  latitude numeric(10,7),
  longitude numeric(10,7),
  is_default boolean not null default false,
  created_at timestamptz not null default now()
);

create unique index if not exists uq_store_default_shipping_address
  on public.store_shipping_addresses(store_id) where is_default;

create table if not exists public.couriers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  code text not null unique,
  logo_path text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.courier_services (
  id uuid primary key default gen_random_uuid(),
  courier_id uuid not null references public.couriers(id) on delete restrict,
  service_code text not null,
  service_name text not null,
  service_type text,
  is_active boolean not null default true,
  unique (courier_id, service_code)
);

create table if not exists public.store_courier_settings (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete restrict,
  courier_service_id uuid not null references public.courier_services(id) on delete restrict,
  is_enabled boolean not null default true,
  created_at timestamptz not null default now(),
  unique (store_id, courier_service_id)
);

create table if not exists public.checkout_shipping_options (
  id uuid primary key default gen_random_uuid(),
  checkout_store_group_id uuid not null references public.checkout_store_groups(id) on delete restrict,
  courier_service_id uuid not null references public.courier_services(id) on delete restrict,
  origin_address_snapshot jsonb not null,
  destination_address_snapshot jsonb not null,
  weight_gram integer not null check (weight_gram >= 0),
  shipping_cost bigint not null check (shipping_cost >= 0),
  estimated_delivery text,
  is_selected boolean not null default false,
  created_at timestamptz not null default now()
);

create unique index if not exists uq_selected_shipping_option
  on public.checkout_shipping_options(checkout_store_group_id)
  where is_selected;

create table if not exists public.shipments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete restrict,
  courier_service_id uuid not null references public.courier_services(id) on delete restrict,
  origin_address_snapshot jsonb not null,
  destination_address_snapshot jsonb not null,
  awb_number text,
  provider_shipment_id text,
  shipping_cost bigint not null check (shipping_cost >= 0),
  shipping_status text not null default 'pending'
    check (shipping_status in ('pending','awaiting_wallet_balance','booking','booked',
      'picked_up','in_transit','delivered','failed','cancelled','returned')),
  label_path text,
  shipped_at timestamptz,
  delivered_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists uq_shipment_awb
  on public.shipments(awb_number) where awb_number is not null;

create table if not exists public.shipment_tracking_events (
  id uuid primary key default gen_random_uuid(),
  shipment_id uuid not null references public.shipments(id) on delete restrict,
  status_code text,
  status_description text not null,
  location text,
  event_time timestamptz,
  raw_payload jsonb,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- 9. SELLER SHIPPING WALLET
-- Ledger rows are append-only by policy. Balance changes must be
-- performed by trusted server-side transactions only.
-- ------------------------------------------------------------

create table if not exists public.shipping_wallets (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null unique references public.stores(id) on delete restrict,
  available_balance bigint not null default 0 check (available_balance >= 0),
  ledger_balance bigint not null default 0 check (ledger_balance >= 0),
  wallet_status text not null default 'active'
    check (wallet_status in ('active','frozen','closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.shipping_wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  wallet_id uuid not null references public.shipping_wallets(id) on delete restrict,
  transaction_number text not null unique,
  transaction_type text not null
    check (transaction_type in ('topup','shipment_debit','adjustment_credit',
      'adjustment_debit','refund','reversal')),
  direction text not null check (direction in ('credit','debit')),
  amount bigint not null check (amount > 0),
  balance_before bigint not null check (balance_before >= 0),
  balance_after bigint not null check (balance_after >= 0),
  reference_type text,
  reference_id uuid,
  description text,
  status text not null default 'posted'
    check (status in ('pending','posted','reversed','failed')),
  idempotency_key text not null unique,
  created_at timestamptz not null default now()
);

create table if not exists public.shipping_wallet_topups (
  id uuid primary key default gen_random_uuid(),
  wallet_id uuid not null references public.shipping_wallets(id) on delete restrict,
  payment_id uuid references public.payments(id) on delete restrict,
  topup_reference text not null unique,
  amount bigint not null check (amount > 0),
  status text not null default 'pending'
    check (status in ('pending','paid','failed','expired','cancelled')),
  paid_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.shipping_wallet_holds (
  id uuid primary key default gen_random_uuid(),
  wallet_id uuid not null references public.shipping_wallets(id) on delete restrict,
  shipment_id uuid not null references public.shipments(id) on delete restrict,
  amount bigint not null check (amount > 0),
  hold_status text not null default 'held'
    check (hold_status in ('held','captured','released','expired')),
  expires_at timestamptz,
  released_at timestamptz,
  created_at timestamptz not null default now(),
  unique (shipment_id)
);

create table if not exists public.shipment_cost_transactions (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete restrict,
  shipment_id uuid not null references public.shipments(id) on delete restrict,
  wallet_transaction_id uuid references public.shipping_wallet_transactions(id) on delete restrict,
  amount bigint not null check (amount >= 0),
  transaction_status text not null default 'pending'
    check (transaction_status in ('pending','succeeded','failed','reversed')),
  provider_reference text,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- 10. SUBSCRIPTIONS & PROMOTIONS
-- ------------------------------------------------------------

create table if not exists public.subscription_plans (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  price_monthly bigint not null default 0 check (price_monthly >= 0),
  price_yearly bigint not null default 0 check (price_yearly >= 0),
  product_limit integer check (product_limit is null or product_limit >= 0),
  image_limit integer check (image_limit is null or image_limit >= 0),
  feature_limits jsonb not null default '{}'::jsonb,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.store_subscriptions (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete restrict,
  plan_id uuid not null references public.subscription_plans(id) on delete restrict,
  status text not null default 'active'
    check (status in ('trialing','active','past_due','cancelled','expired')),
  billing_cycle text not null default 'monthly'
    check (billing_cycle in ('monthly','yearly')),
  started_at timestamptz not null default now(),
  current_period_start timestamptz,
  current_period_end timestamptz,
  cancelled_at timestamptz,
  created_at timestamptz not null default now()
);

create unique index if not exists uq_store_current_subscription
  on public.store_subscriptions(store_id)
  where status in ('trialing','active','past_due');

create table if not exists public.subscription_invoices (
  id uuid primary key default gen_random_uuid(),
  subscription_id uuid not null references public.store_subscriptions(id) on delete restrict,
  invoice_number text not null unique,
  amount bigint not null check (amount >= 0),
  status text not null default 'pending'
    check (status in ('pending','paid','overdue','void','refunded')),
  due_at timestamptz,
  paid_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.discount_campaigns (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete restrict,
  name text not null,
  discount_type text not null check (discount_type in ('percentage','fixed')),
  discount_value bigint not null check (discount_value > 0),
  minimum_purchase bigint not null default 0 check (minimum_purchase >= 0),
  maximum_discount bigint check (maximum_discount is null or maximum_discount >= 0),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  usage_limit integer check (usage_limit is null or usage_limit >= 0),
  status text not null default 'draft'
    check (status in ('draft','active','paused','expired')),
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);

create table if not exists public.vouchers (
  id uuid primary key default gen_random_uuid(),
  store_id uuid references public.stores(id) on delete restrict,
  code citext not null unique,
  discount_type text not null check (discount_type in ('percentage','fixed')),
  discount_value bigint not null check (discount_value > 0),
  minimum_purchase bigint not null default 0 check (minimum_purchase >= 0),
  maximum_discount bigint check (maximum_discount is null or maximum_discount >= 0),
  usage_limit integer check (usage_limit is null or usage_limit >= 0),
  usage_per_user integer check (usage_per_user is null or usage_per_user >= 0),
  starts_at timestamptz,
  ends_at timestamptz,
  status text not null default 'draft'
    check (status in ('draft','active','paused','expired')),
  created_at timestamptz not null default now()
);

create table if not exists public.voucher_redemptions (
  id uuid primary key default gen_random_uuid(),
  voucher_id uuid not null references public.vouchers(id) on delete restrict,
  user_id uuid not null references public.profiles(id) on delete restrict,
  order_id uuid not null references public.orders(id) on delete restrict,
  discount_amount bigint not null check (discount_amount >= 0),
  redeemed_at timestamptz not null default now(),
  unique (voucher_id, order_id)
);

create table if not exists public.boost_packages (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  duration_hours integer not null check (duration_hours > 0),
  price bigint not null check (price >= 0),
  is_active boolean not null default true
);

create table if not exists public.product_boosts (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete restrict,
  product_id uuid not null references public.products(id) on delete restrict,
  boost_package_id uuid not null references public.boost_packages(id) on delete restrict,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  amount bigint not null check (amount >= 0),
  status text not null default 'pending'
    check (status in ('pending','active','completed','cancelled')),
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);

-- ------------------------------------------------------------
-- 11. ADVERTISING
-- ------------------------------------------------------------

create table if not exists public.advertiser_accounts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  business_name text not null,
  account_status text not null default 'pending'
    check (account_status in ('pending','active','suspended','closed')),
  created_at timestamptz not null default now()
);

create table if not exists public.ad_campaigns (
  id uuid primary key default gen_random_uuid(),
  advertiser_account_id uuid not null references public.advertiser_accounts(id) on delete restrict,
  campaign_name text not null,
  campaign_type text not null,
  budget_total bigint not null check (budget_total >= 0),
  budget_daily bigint check (budget_daily is null or budget_daily >= 0),
  starts_at timestamptz,
  ends_at timestamptz,
  campaign_status text not null default 'draft'
    check (campaign_status in ('draft','pending_review','active','paused','completed','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.ad_creatives (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid not null references public.ad_campaigns(id) on delete restrict,
  headline text not null,
  description text,
  image_path text,
  destination_url text,
  moderation_status text not null default 'pending'
    check (moderation_status in ('pending','approved','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.ad_impressions (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid not null references public.ad_campaigns(id) on delete restrict,
  creative_id uuid not null references public.ad_creatives(id) on delete restrict,
  user_id uuid references public.profiles(id) on delete set null,
  impression_key text not null unique,
  occurred_at timestamptz not null default now()
);

create table if not exists public.ad_clicks (
  id uuid primary key default gen_random_uuid(),
  campaign_id uuid not null references public.ad_campaigns(id) on delete restrict,
  creative_id uuid not null references public.ad_creatives(id) on delete restrict,
  user_id uuid references public.profiles(id) on delete set null,
  click_key text not null unique,
  occurred_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- 12. KYC, TRUST & RISK
-- ------------------------------------------------------------

create table if not exists public.kyc_submissions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete restrict,
  verification_type text not null,
  status text not null default 'pending'
    check (status in ('pending','in_review','verified','rejected','expired')),
  submitted_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewed_by uuid references public.profiles(id) on delete set null,
  rejection_reason text,
  created_at timestamptz not null default now()
);

create table if not exists public.kyc_documents (
  id uuid primary key default gen_random_uuid(),
  kyc_submission_id uuid not null references public.kyc_submissions(id) on delete restrict,
  document_type text not null,
  storage_path text not null,
  document_status text not null default 'uploaded'
    check (document_status in ('uploaded','processing','accepted','rejected')),
  uploaded_at timestamptz not null default now()
);

create table if not exists public.kyc_extraction_results (
  id uuid primary key default gen_random_uuid(),
  kyc_submission_id uuid not null references public.kyc_submissions(id) on delete restrict,
  extraction_provider text,
  extracted_data jsonb not null default '{}'::jsonb,
  confidence_score numeric(5,2) check (confidence_score between 0 and 100),
  processing_status text not null default 'pending'
    check (processing_status in ('pending','completed','failed','review_required')),
  processed_at timestamptz
);

create table if not exists public.trust_scores (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete restrict,
  store_id uuid references public.stores(id) on delete restrict,
  score numeric(6,2) not null check (score between 0 and 100),
  score_version text not null,
  risk_level text not null check (risk_level in ('low','medium','high','unknown')),
  confidence_score numeric(5,2) check (confidence_score between 0 and 100),
  calculation_status text not null default 'completed'
    check (calculation_status in ('pending','completed','failed','review_required')),
  calculated_at timestamptz not null default now(),
  check (user_id is not null or store_id is not null)
);

create table if not exists public.trust_score_factors (
  id uuid primary key default gen_random_uuid(),
  trust_score_id uuid not null references public.trust_scores(id) on delete restrict,
  factor_code text not null,
  factor_score numeric(6,2),
  factor_weight numeric(6,4),
  explanation text
);

create table if not exists public.risk_flags (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete restrict,
  store_id uuid references public.stores(id) on delete restrict,
  flag_type text not null,
  severity text not null check (severity in ('low','medium','high','critical')),
  description text,
  status text not null default 'open'
    check (status in ('open','investigating','resolved','dismissed')),
  reviewed_by uuid references public.profiles(id) on delete set null,
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  check (user_id is not null or store_id is not null)
);

-- ------------------------------------------------------------
-- 13. REVIEWS & NOTIFICATIONS
-- ------------------------------------------------------------

create table if not exists public.product_reviews (
  id uuid primary key default gen_random_uuid(),
  order_item_id uuid not null unique references public.order_items(id) on delete restrict,
  product_id uuid references public.products(id) on delete set null,
  store_id uuid not null references public.stores(id) on delete restrict,
  user_id uuid not null references public.profiles(id) on delete restrict,
  rating integer not null check (rating between 1 and 5),
  review_text text,
  review_status text not null default 'published'
    check (review_status in ('pending','published','hidden','rejected')),
  created_at timestamptz not null default now()
);

create table if not exists public.review_images (
  id uuid primary key default gen_random_uuid(),
  review_id uuid not null references public.product_reviews(id) on delete restrict,
  storage_path text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.store_reviews (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders(id) on delete restrict,
  store_id uuid not null references public.stores(id) on delete restrict,
  user_id uuid not null references public.profiles(id) on delete restrict,
  rating integer not null check (rating between 1 and 5),
  review_text text,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  notification_type text not null,
  title text not null,
  message text not null,
  reference_type text,
  reference_id uuid,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.notification_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  channel text not null check (channel in ('in_app','email','sms','whatsapp','push')),
  notification_type text not null,
  is_enabled boolean not null default true,
  unique (user_id, channel, notification_type)
);

create table if not exists public.notification_deliveries (
  id uuid primary key default gen_random_uuid(),
  notification_id uuid not null references public.notifications(id) on delete cascade,
  channel text not null,
  delivery_status text not null default 'queued'
    check (delivery_status in ('queued','sent','delivered','failed')),
  provider_reference text,
  delivered_at timestamptz,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- 14. ADMIN, AUDIT & PLATFORM SETTINGS
-- ------------------------------------------------------------

create table if not exists public.admin_audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_user_id uuid references public.profiles(id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id uuid,
  old_values jsonb,
  new_values jsonb,
  ip_address inet,
  created_at timestamptz not null default now()
);

create table if not exists public.moderation_queue (
  id uuid primary key default gen_random_uuid(),
  entity_type text not null,
  entity_id uuid not null,
  submitted_by uuid references public.profiles(id) on delete set null,
  moderation_status text not null default 'pending'
    check (moderation_status in ('pending','approved','rejected')),
  assigned_to uuid references public.profiles(id) on delete set null,
  decision_notes text,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.platform_settings (
  id uuid primary key default gen_random_uuid(),
  setting_key text not null unique,
  setting_value jsonb not null default '{}'::jsonb,
  description text,
  updated_by uuid references public.profiles(id) on delete set null,
  updated_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- 15. FINANCIAL LEDGER & RECONCILIATION
-- ------------------------------------------------------------

create table if not exists public.financial_accounts (
  id uuid primary key default gen_random_uuid(),
  account_code text not null unique,
  account_name text not null,
  account_type text not null
    check (account_type in ('asset','liability','equity','revenue','expense')),
  currency text not null default 'IDR' check (currency = 'IDR'),
  is_active boolean not null default true
);

create table if not exists public.financial_journals (
  id uuid primary key default gen_random_uuid(),
  journal_number text not null unique,
  reference_type text not null,
  reference_id uuid,
  description text,
  status text not null default 'draft'
    check (status in ('draft','posted','reversed')),
  posted_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.financial_journal_lines (
  id uuid primary key default gen_random_uuid(),
  journal_id uuid not null references public.financial_journals(id) on delete restrict,
  account_id uuid not null references public.financial_accounts(id) on delete restrict,
  debit bigint not null default 0 check (debit >= 0),
  credit bigint not null default 0 check (credit >= 0),
  created_at timestamptz not null default now(),
  check (not (debit > 0 and credit > 0)),
  check (debit > 0 or credit > 0)
);

create table if not exists public.reconciliation_records (
  id uuid primary key default gen_random_uuid(),
  provider_id uuid references public.payment_providers(id) on delete restrict,
  external_reference text,
  internal_reference text,
  expected_amount bigint check (expected_amount is null or expected_amount >= 0),
  actual_amount bigint check (actual_amount is null or actual_amount >= 0),
  reconciliation_status text not null default 'pending'
    check (reconciliation_status in ('pending','matched','mismatch','ignored')),
  reconciled_at timestamptz,
  created_at timestamptz not null default now()
);

-- Validate journal balancing when a journal is posted.
create or replace function app_private.assert_journal_balanced()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_debit bigint;
  v_credit bigint;
begin
  if new.status = 'posted' and old.status is distinct from 'posted' then
    select coalesce(sum(debit),0), coalesce(sum(credit),0)
      into v_debit, v_credit
    from public.financial_journal_lines
    where journal_id = new.id;

    if v_debit = 0 or v_debit <> v_credit then
      raise exception 'Jurnal tidak balance: debit %, credit %', v_debit, v_credit;
    end if;

    new.posted_at := coalesce(new.posted_at, now());
  end if;
  return new;
end;
$$;

drop trigger if exists trg_assert_journal_balanced on public.financial_journals;
create trigger trg_assert_journal_balanced
before update of status on public.financial_journals
for each row execute function app_private.assert_journal_balanced();

-- ------------------------------------------------------------
-- 16. INDEXES
-- ------------------------------------------------------------

create index if not exists idx_user_roles_user_active
  on public.user_roles(user_id, role) where is_active;

create index if not exists idx_addresses_user
  on public.user_addresses(user_id);

create index if not exists idx_products_store_status_created
  on public.products(store_id, status, created_at desc);

create index if not exists idx_products_category_status
  on public.products(category_id, status);

create index if not exists idx_products_active_published
  on public.products(published_at desc) where status = 'active' and moderation_status = 'approved';

create index if not exists idx_variants_product_active
  on public.product_variants(product_id) where is_active;

create index if not exists idx_orders_buyer_created
  on public.orders(buyer_user_id, created_at desc);

create index if not exists idx_orders_store_created
  on public.orders(store_id, created_at desc);

create index if not exists idx_orders_store_status
  on public.orders(store_id, order_status, created_at desc);

create index if not exists idx_order_items_order
  on public.order_items(order_id);

create index if not exists idx_payments_order
  on public.payments(order_id);

create index if not exists idx_payments_status_created
  on public.payments(status, created_at desc);

create index if not exists idx_shipments_order
  on public.shipments(order_id);

create index if not exists idx_shipments_status
  on public.shipments(shipping_status, created_at desc);

create index if not exists idx_tracking_shipment_time
  on public.shipment_tracking_events(shipment_id, event_time desc);

create index if not exists idx_wallet_tx_wallet_created
  on public.shipping_wallet_transactions(wallet_id, created_at desc);

create index if not exists idx_notifications_user_created
  on public.notifications(user_id, created_at desc);

create index if not exists idx_kyc_user_created
  on public.kyc_submissions(user_id, created_at desc);

create index if not exists idx_trust_scores_user_calculated
  on public.trust_scores(user_id, calculated_at desc);

-- ------------------------------------------------------------
-- 17. UPDATED_AT TRIGGERS
-- ------------------------------------------------------------

do $$
declare
  t text;
begin
  foreach t in array array[
    'profiles','user_addresses','stores','store_settings',
    'store_theme_assignments','products','product_variants',
    'carts','cart_items','orders','payments','shipments',
    'shipping_wallets'
  ]
  loop
    execute format('drop trigger if exists trg_%I_updated_at on public.%I', t, t);
    execute format(
      'create trigger trg_%I_updated_at before update on public.%I for each row execute function public.set_updated_at()',
      t, t
    );
  end loop;
end $$;

-- ------------------------------------------------------------
-- 18. RLS ENABLEMENT
-- ------------------------------------------------------------

do $$
declare
  t text;
begin
  foreach t in array array[
    'profiles','user_roles','user_addresses','user_sessions',
    'provinces','cities','districts','villages',
    'stores','store_settings','store_themes','store_theme_assignments','store_domains',
    'reserved_store_slugs','categories','products','product_images','product_variants',
    'product_attributes','product_attribute_values','inventory_movements',
    'product_favorites','store_favorites','search_logs','carts','cart_items',
    'checkout_sessions','checkout_store_groups','orders','order_items',
    'order_status_histories','order_cancellations','payment_providers','payments',
    'payment_events','payment_settlements','order_refunds',
    'store_shipping_addresses','couriers','courier_services','store_courier_settings',
    'checkout_shipping_options','shipments','shipment_tracking_events',
    'shipping_wallets','shipping_wallet_transactions','shipping_wallet_topups',
    'shipping_wallet_holds','shipment_cost_transactions',
    'subscription_plans','store_subscriptions','subscription_invoices',
    'discount_campaigns','vouchers','voucher_redemptions','boost_packages','product_boosts',
    'advertiser_accounts','ad_campaigns','ad_creatives','ad_impressions','ad_clicks',
    'kyc_submissions','kyc_documents','kyc_extraction_results','trust_scores',
    'trust_score_factors','risk_flags','product_reviews','review_images','store_reviews',
    'notifications','notification_preferences','notification_deliveries',
    'admin_audit_logs','moderation_queue','platform_settings',
    'financial_accounts','financial_journals','financial_journal_lines','reconciliation_records'
  ]
  loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

-- ------------------------------------------------------------
-- 19. RLS POLICIES — PUBLIC CATALOG / OWNER DATA / STAFF
-- All client writes to payment, wallet ledger, KYC decisions,
-- financial ledger, audit logs and webhook events are withheld.
-- Those writes must be performed by trusted backend code.
-- ------------------------------------------------------------

-- Public read-only reference data.
create policy "active provinces readable"
on public.provinces for select to anon, authenticated
using (is_active);

create policy "active cities readable"
on public.cities for select to anon, authenticated
using (is_active);

create policy "active districts readable"
on public.districts for select to anon, authenticated
using (is_active);

create policy "active villages readable"
on public.villages for select to anon, authenticated
using (is_active);

create policy "active categories readable"
on public.categories for select to anon, authenticated
using (is_active);

create policy "active themes readable"
on public.store_themes for select to anon, authenticated
using (is_active);

create policy "active plans readable"
on public.subscription_plans for select to anon, authenticated
using (is_active);

create policy "active couriers readable"
on public.couriers for select to anon, authenticated
using (is_active);

create policy "active courier services readable"
on public.courier_services for select to anon, authenticated
using (is_active);

create policy "active boost packages readable"
on public.boost_packages for select to anon, authenticated
using (is_active);

-- Profiles.
create policy "profile owner or staff reads profile"
on public.profiles for select to authenticated
using (id = (select auth.uid()) or app_private.is_platform_staff());

create policy "profile owner updates own profile"
on public.profiles for update to authenticated
using (id = (select auth.uid()))
with check (id = (select auth.uid()));

-- Roles: users can read their own roles; staff can read all.
create policy "users read own roles or staff"
on public.user_roles for select to authenticated
using (user_id = (select auth.uid()) or app_private.is_platform_staff());

-- Addresses.
create policy "address owner manages addresses"
on public.user_addresses for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

-- Stores: public reads active stores; owner reads own store; staff reads all.
create policy "public reads active stores"
on public.stores for select to anon, authenticated
using (store_status = 'active');

create policy "owner reads own store"
on public.stores for select to authenticated
using (owner_user_id = (select auth.uid()) or app_private.is_platform_staff());

create policy "owner creates own store"
on public.stores for insert to authenticated
with check (owner_user_id = (select auth.uid()));

create policy "owner updates own store"
on public.stores for update to authenticated
using (owner_user_id = (select auth.uid()))
with check (owner_user_id = (select auth.uid()));

create policy "staff manages stores"
on public.stores for all to authenticated
using (app_private.is_platform_staff())
with check (app_private.is_platform_staff());

create policy "owner manages store settings"
on public.store_settings for all to authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())))
with check (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())));

create policy "public reads store theme assignments"
on public.store_theme_assignments for select to anon, authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.store_status = 'active'));

create policy "owner manages theme assignment"
on public.store_theme_assignments for all to authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())))
with check (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())));

create policy "owner reads store domains"
on public.store_domains for select to authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())) or app_private.is_platform_staff());

-- Product catalog.
create policy "public reads approved active products"
on public.products for select to anon, authenticated
using (
  status = 'active' and moderation_status = 'approved'
  and exists (select 1 from public.stores s where s.id = store_id and s.store_status = 'active')
);

create policy "seller reads own products"
on public.products for select to authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid()))
       or app_private.is_platform_staff());

create policy "seller creates own products"
on public.products for insert to authenticated
with check (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())));

create policy "seller updates own products"
on public.products for update to authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())))
with check (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())));

create policy "public reads product images"
on public.product_images for select to anon, authenticated
using (exists (
  select 1 from public.products p join public.stores s on s.id = p.store_id
  where p.id = product_id and p.status = 'active'
    and p.moderation_status = 'approved' and s.store_status = 'active'
));

create policy "seller manages product images"
on public.product_images for all to authenticated
using (exists (select 1 from public.products p join public.stores s on s.id = p.store_id
  where p.id = product_id and s.owner_user_id = (select auth.uid())))
with check (exists (select 1 from public.products p join public.stores s on s.id = p.store_id
  where p.id = product_id and s.owner_user_id = (select auth.uid())));

create policy "public reads active variants"
on public.product_variants for select to anon, authenticated
using (is_active and exists (
  select 1 from public.products p join public.stores s on s.id = p.store_id
  where p.id = product_id and p.status = 'active'
    and p.moderation_status = 'approved' and s.store_status = 'active'
));

create policy "seller manages variants"
on public.product_variants for all to authenticated
using (exists (select 1 from public.products p join public.stores s on s.id = p.store_id
  where p.id = product_id and s.owner_user_id = (select auth.uid())))
with check (exists (select 1 from public.products p join public.stores s on s.id = p.store_id
  where p.id = product_id and s.owner_user_id = (select auth.uid())));

create policy "public reads attributes"
on public.product_attributes for select to anon, authenticated
using (true);

create policy "public reads product attribute values"
on public.product_attribute_values for select to anon, authenticated
using (exists (select 1 from public.products p where p.id = product_id
  and p.status = 'active' and p.moderation_status = 'approved'));

create policy "seller manages attribute values"
on public.product_attribute_values for all to authenticated
using (exists (select 1 from public.products p join public.stores s on s.id = p.store_id
  where p.id = product_id and s.owner_user_id = (select auth.uid())))
with check (exists (select 1 from public.products p join public.stores s on s.id = p.store_id
  where p.id = product_id and s.owner_user_id = (select auth.uid())));

-- Favorites and carts.
create policy "users manage own product favorites"
on public.product_favorites for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

create policy "users manage own store favorites"
on public.store_favorites for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

create policy "users manage own carts"
on public.carts for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

create policy "users manage own cart items"
on public.cart_items for all to authenticated
using (exists (select 1 from public.carts c where c.id = cart_id and c.user_id = (select auth.uid())))
with check (exists (select 1 from public.carts c where c.id = cart_id and c.user_id = (select auth.uid())));

-- Checkout and orders.
create policy "buyer reads own checkout"
on public.checkout_sessions for select to authenticated
using (buyer_user_id = (select auth.uid()));

create policy "buyer creates own checkout"
on public.checkout_sessions for insert to authenticated
with check (buyer_user_id = (select auth.uid()));

create policy "buyer reads own orders"
on public.orders for select to authenticated
using (buyer_user_id = (select auth.uid()));

create policy "seller reads store orders"
on public.orders for select to authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid()))
       or app_private.is_platform_staff());

create policy "buyer reads own order items"
on public.order_items for select to authenticated
using (exists (select 1 from public.orders o where o.id = order_id and o.buyer_user_id = (select auth.uid())));

create policy "seller reads own order items"
on public.order_items for select to authenticated
using (exists (select 1 from public.orders o join public.stores s on s.id = o.store_id
  where o.id = order_id and s.owner_user_id = (select auth.uid())));

create policy "buyer reads own order history"
on public.order_status_histories for select to authenticated
using (exists (select 1 from public.orders o where o.id = order_id and o.buyer_user_id = (select auth.uid())));

create policy "seller reads order history"
on public.order_status_histories for select to authenticated
using (exists (select 1 from public.orders o join public.stores s on s.id = o.store_id
  where o.id = order_id and s.owner_user_id = (select auth.uid())));

-- Payments: only the buyer and store owner can read payment status.
create policy "buyer reads own payments"
on public.payments for select to authenticated
using (exists (select 1 from public.orders o where o.id = order_id and o.buyer_user_id = (select auth.uid())));

create policy "seller reads store payment status"
on public.payments for select to authenticated
using (exists (select 1 from public.orders o join public.stores s on s.id = o.store_id
  where o.id = order_id and s.owner_user_id = (select auth.uid())));

-- Shipping.
create policy "seller manages own shipping addresses"
on public.store_shipping_addresses for all to authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())))
with check (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())));

create policy "seller manages own courier settings"
on public.store_courier_settings for all to authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())))
with check (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())));

create policy "buyer and seller read shipment"
on public.shipments for select to authenticated
using (exists (
  select 1 from public.orders o
  join public.stores s on s.id = o.store_id
  where o.id = order_id
    and (o.buyer_user_id = (select auth.uid()) or s.owner_user_id = (select auth.uid()))
));

create policy "buyer and seller read tracking"
on public.shipment_tracking_events for select to authenticated
using (exists (
  select 1 from public.shipments sh
  join public.orders o on o.id = sh.order_id
  join public.stores s on s.id = o.store_id
  where sh.id = shipment_id
    and (o.buyer_user_id = (select auth.uid()) or s.owner_user_id = (select auth.uid()))
));

-- Wallet: owner can read balance and transactions, but cannot write.
create policy "seller reads own shipping wallet"
on public.shipping_wallets for select to authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid()))
       or app_private.is_platform_staff());

create policy "seller reads own wallet transactions"
on public.shipping_wallet_transactions for select to authenticated
using (exists (select 1 from public.shipping_wallets w join public.stores s on s.id = w.store_id
  where w.id = wallet_id and s.owner_user_id = (select auth.uid()))
  or app_private.is_platform_staff());

create policy "seller reads own wallet topups"
on public.shipping_wallet_topups for select to authenticated
using (exists (select 1 from public.shipping_wallets w join public.stores s on s.id = w.store_id
  where w.id = wallet_id and s.owner_user_id = (select auth.uid())));

-- Subscriptions.
create policy "seller reads own subscriptions"
on public.store_subscriptions for select to authenticated
using (exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid())));

create policy "seller reads own subscription invoices"
on public.subscription_invoices for select to authenticated
using (exists (select 1 from public.store_subscriptions sub
  join public.stores s on s.id = sub.store_id
  where sub.id = subscription_id and s.owner_user_id = (select auth.uid())));

-- Reviews.
create policy "public reads published product reviews"
on public.product_reviews for select to anon, authenticated
using (review_status = 'published');

create policy "buyer reads own product reviews"
on public.product_reviews for select to authenticated
using (user_id = (select auth.uid()));

create policy "buyer creates own product reviews"
on public.product_reviews for insert to authenticated
with check (
  user_id = (select auth.uid())
  and exists (
    select 1 from public.order_items oi
    join public.orders o on o.id = oi.order_id
    where oi.id = order_item_id
      and o.buyer_user_id = (select auth.uid())
      and o.order_status in ('delivered','completed')
  )
);

create policy "public reads store reviews"
on public.store_reviews for select to anon, authenticated
using (true);

create policy "buyer creates own store reviews"
on public.store_reviews for insert to authenticated
with check (
  user_id = (select auth.uid())
  and exists (select 1 from public.orders o where o.id = order_id
    and o.buyer_user_id = (select auth.uid())
    and o.order_status in ('delivered','completed'))
);

-- Notifications.
create policy "users read own notifications"
on public.notifications for select to authenticated
using (user_id = (select auth.uid()));

create policy "users update own notifications"
on public.notifications for update to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

create policy "users manage own notification preferences"
on public.notification_preferences for all to authenticated
using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

-- KYC: owner can read own submission metadata; documents/results private.
create policy "user reads own kyc submissions"
on public.kyc_submissions for select to authenticated
using (user_id = (select auth.uid()) or app_private.is_platform_staff());

create policy "user creates own kyc submission"
on public.kyc_submissions for insert to authenticated
with check (user_id = (select auth.uid()));

create policy "user reads own kyc documents"
on public.kyc_documents for select to authenticated
using (exists (select 1 from public.kyc_submissions k
  where k.id = kyc_submission_id and k.user_id = (select auth.uid()))
  or app_private.is_platform_staff());

create policy "user reads own trust scores"
on public.trust_scores for select to authenticated
using (user_id = (select auth.uid())
  or exists (select 1 from public.stores s where s.id = store_id and s.owner_user_id = (select auth.uid()))
  or app_private.is_platform_staff());

-- Staff-only operational records.
create policy "staff reads admin audit logs"
on public.admin_audit_logs for select to authenticated
using (app_private.is_platform_staff());

create policy "staff reads moderation queue"
on public.moderation_queue for select to authenticated
using (app_private.is_platform_staff());

create policy "staff reads platform settings"
on public.platform_settings for select to authenticated
using (app_private.is_platform_staff());

create policy "staff reads risk flags"
on public.risk_flags for select to authenticated
using (app_private.is_platform_staff());

create policy "staff reads financial accounts"
on public.financial_accounts for select to authenticated
using (app_private.is_platform_staff());

create policy "staff reads financial journals"
on public.financial_journals for select to authenticated
using (app_private.is_platform_staff());

create policy "staff reads financial journal lines"
on public.financial_journal_lines for select to authenticated
using (app_private.is_platform_staff());

create policy "staff reads reconciliation records"
on public.reconciliation_records for select to authenticated
using (app_private.is_platform_staff());

-- Advertiser ownership read access.
create policy "advertiser reads own account"
on public.advertiser_accounts for select to authenticated
using (user_id = (select auth.uid()) or app_private.is_platform_staff());

create policy "advertiser creates own account"
on public.advertiser_accounts for insert to authenticated
with check (user_id = (select auth.uid()));

create policy "advertiser reads own campaigns"
on public.ad_campaigns for select to authenticated
using (exists (select 1 from public.advertiser_accounts a
  where a.id = advertiser_account_id and a.user_id = (select auth.uid()))
  or app_private.is_platform_staff());

create policy "advertiser creates own campaigns"
on public.ad_campaigns for insert to authenticated
with check (exists (select 1 from public.advertiser_accounts a
  where a.id = advertiser_account_id and a.user_id = (select auth.uid())));

create policy "advertiser reads own creatives"
on public.ad_creatives for select to authenticated
using (exists (select 1 from public.ad_campaigns c
  join public.advertiser_accounts a on a.id = c.advertiser_account_id
  where c.id = campaign_id and a.user_id = (select auth.uid()))
  or app_private.is_platform_staff());

-- ------------------------------------------------------------
-- 20. GRANTS
-- RLS is not a substitute for SQL privileges. Grant only what
-- client roles need. Sensitive write operations remain server-side.
-- ------------------------------------------------------------

grant usage on schema public to anon, authenticated;

grant select on
  public.provinces, public.cities, public.districts, public.villages,
  public.categories, public.store_themes, public.subscription_plans,
  public.couriers, public.courier_services, public.boost_packages
to anon, authenticated;

grant select on
  public.stores, public.products, public.product_images,
  public.product_variants, public.product_attributes,
  public.product_attribute_values, public.product_reviews,
  public.store_reviews
to anon, authenticated;

grant select, insert, update on
  public.profiles, public.user_addresses, public.stores,
  public.store_settings, public.store_theme_assignments,
  public.store_domains, public.products, public.product_images,
  public.product_variants, public.product_attribute_values,
  public.product_favorites, public.store_favorites,
  public.carts, public.cart_items, public.checkout_sessions,
  public.product_reviews, public.store_reviews,
  public.notifications, public.notification_preferences
to authenticated;

grant select on
  public.orders, public.order_items, public.order_status_histories,
  public.payments, public.shipments, public.shipment_tracking_events,
  public.shipping_wallets, public.shipping_wallet_transactions,
  public.shipping_wallet_topups, public.store_subscriptions,
  public.subscription_invoices, public.kyc_submissions,
  public.kyc_documents, public.trust_scores
to authenticated;

-- No client grants for INSERT/UPDATE/DELETE on:
-- payment_events, payment_settlements, financial_journals,
-- financial_journal_lines, wallet ledger mutations, wallet holds,
-- KYC extraction results, risk scoring writes, audit logs.
-- Use trusted backend / Edge Functions with server-side authorization.

commit;

-- ============================================================
-- END OF BASELINE SCHEMA
--
-- AFTER RUNNING:
-- 1. Populate geography master data from authoritative source.
-- 2. Configure private Storage buckets and Storage RLS policies.
-- 3. Configure payment/courier secrets in Supabase Vault or
--    Edge Function secrets, never in public tables.
-- 4. Implement and test server-side transactional functions.
-- 5. Test RLS using separate buyer, seller, staff and anonymous users.
-- 6. Run Supabase database advisors and inspect query plans.
-- ============================================================
