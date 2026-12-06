-- ============================================================
-- UMKM.ID — SEED REFERENSI (F1b)
-- Idempotent. Provinsi = 38 provinsi resmi (kode BPS 2 digit).
-- Kota = SUBSET 40 kota besar (kode BPS 4 digit) — bukan dataset
-- lengkap 500+ kabupaten/kota; lengkapi dari dataset resmi
-- (Kemendagri/BPS) sebelum produksi.
-- ============================================================

-- 1. PROVINSI (38, kode BPS resmi)
insert into public.provinces (code, name) values
 ('11','Aceh'),('12','Sumatera Utara'),('13','Sumatera Barat'),('14','Riau'),
 ('15','Jambi'),('16','Sumatera Selatan'),('17','Bengkulu'),('18','Lampung'),
 ('19','Kepulauan Bangka Belitung'),('21','Kepulauan Riau'),
 ('31','DKI Jakarta'),('32','Jawa Barat'),('33','Jawa Tengah'),
 ('34','Daerah Istimewa Yogyakarta'),('35','Jawa Timur'),('36','Banten'),
 ('51','Bali'),('52','Nusa Tenggara Barat'),('53','Nusa Tenggara Timur'),
 ('61','Kalimantan Barat'),('62','Kalimantan Tengah'),('63','Kalimantan Selatan'),
 ('64','Kalimantan Timur'),('65','Kalimantan Utara'),
 ('71','Sulawesi Utara'),('72','Sulawesi Tengah'),('73','Sulawesi Selatan'),
 ('74','Sulawesi Tenggara'),('75','Gorontalo'),('76','Sulawesi Barat'),
 ('81','Maluku'),('82','Maluku Utara'),
 ('91','Papua Barat'),('92','Papua Barat Daya'),('93','Papua'),
 ('94','Papua Selatan'),('95','Papua Tengah'),('96','Papua Pegunungan')
on conflict (code) do nothing;

-- 2. KOTA (subset kota besar, kode BPS 4 digit)
insert into public.cities (province_id, code, name, city_type)
select p.id, v.code, v.name, 'kota'
from (values
  ('11','1171','Banda Aceh'),
  ('12','1271','Padang'),('12','1275','Medan'),
  ('14','1471','Pekanbaru'),
  ('15','1571','Jambi'),
  ('16','1671','Palembang'),
  ('17','1771','Bengkulu'),
  ('18','1871','Bandar Lampung'),
  ('19','1971','Pangkalpinang'),
  ('21','2171','Batam'),
  ('31','3171','Jakarta Pusat'),('31','3172','Jakarta Utara'),
  ('31','3173','Jakarta Barat'),('31','3174','Jakarta Selatan'),('31','3175','Jakarta Timur'),
  ('32','3271','Bogor'),('32','3273','Bandung'),('32','3275','Bekasi'),('32','3276','Depok'),
  ('33','3374','Semarang'),
  ('34','3471','Yogyakarta'),('34','3476','Surakarta'),
  ('35','3573','Malang'),('35','3578','Surabaya'),
  ('36','3674','Tangerang Selatan'),
  ('51','5171','Denpasar'),
  ('52','5271','Mataram'),
  ('53','5371','Kupang'),
  ('61','6171','Pontianak'),
  ('63','6371','Banjarmasin'),
  ('64','6471','Samarinda'),('64','6474','Balikpapan'),
  ('71','7171','Manado'),
  ('72','7271','Palu'),
  ('73','7371','Makassar'),
  ('74','7471','Kendari'),
  ('75','7571','Gorontalo'),
  ('81','8171','Ambon'),
  ('93','9471','Jayapura')
) as v(pcode, code, name)
join public.provinces p on p.code = v.pcode
on conflict (code) do nothing;

-- 3. TEMA TOKO (4 tema, konfigurasi selaras sistem tema prototipe)
insert into public.store_themes (name, slug, description, configuration) values
 ('UMKM Classic','umkm-classic','Toko merah-putih klasik — tebal, tegas, dipercaya',
   '{"primary":"#dc2626","accent":"#171717","background":"#ffffff","radius":"xl","headerStyle":"solid","heroLayout":"banner"}'),
 ('UMKM Modern','umkm-modern','Merah modern dengan aksen lembut dan banyak ruang putih',
   '{"primary":"#ef4444","accent":"#525252","background":"#fafafa","radius":"2xl","headerStyle":"soft","heroLayout":"split"}'),
 ('UMKM Minimal','umkm-minimal','Bersih dan tenang — fokus pada foto produk',
   '{"primary":"#b91c1c","accent":"#404040","background":"#ffffff","radius":"lg","headerStyle":"plain","heroLayout":"none"}'),
 ('UMKM Bold','umkm-bold','Cerah berani untuk promosi dan diskon agresif',
   '{"primary":"#e11d48","accent":"#facc15","background":"#fff1f2","radius":"xl","headerStyle":"solid","heroLayout":"banner"}')
on conflict (slug) do nothing;

-- 4. PAKET LANGGANAN (sku pembanding prototipe)
insert into public.subscription_plans (name, slug, price_monthly, price_yearly, product_limit, feature_limits) values
 ('Gratis','gratis',0,0,10,'{"themes":["umkm-classic"],"support":"community"}'),
 ('Dasar','dasar',49000,490000,50,'{"themes":["umkm-classic","umkm-modern","umkm-minimal"],"support":"standard"}'),
 ('Niaga','niaga',149000,1490000,300,'{"themes":["umkm-classic","umkm-modern","umkm-minimal","umkm-bold"],"support":"priority","boost_discount":10}')
on conflict (slug) do nothing;

-- 5. PENYEDIA PEMBAYARAN (doku nonaktif sampai kredensial webhook diset)
insert into public.payment_providers (name, provider_code, is_active) values
 ('DOKU','doku',false)
on conflict (provider_code) do nothing;
