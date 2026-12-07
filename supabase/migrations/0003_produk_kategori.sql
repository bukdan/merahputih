-- ============================================================
-- UMKM.ID — F4 KATALOG PRODUK: SEED KATEGORI (idempotent)
-- Tabel public.categories, public.products, dan public.product_variants
-- sudah dibuat di 0001 (harga & stok produk simple hidup di variant).
-- Migrasi ini hanya mengisi referensi kategori root untuk katalog.
-- ============================================================

insert into public.categories (name, slug, sort_order) values
 ('Makanan Olahan','makanan-olahan',1),
 ('Minuman','minuman',2),
 ('Fashion & Tekstil','fashion-tekstil',3),
 ('Kerajinan Tangan','kerajinan-tangan',4),
 ('Kecantikan & Perawatan','kecantikan-perawatan',5),
 ('Herbal & Kesehatan','herbal-kesehatan',6),
 ('Pertanian & Hasil Tani','pertanian-hasil-tani',7),
 ('Peternakan & Perikanan','peternakan-perikanan',8),
 ('Elektronik & Aksesoris','elektronik-aksesoris',9),
 ('Peralatan Rumah Tangga','peralatan-rumah-tangga',10),
 ('Mainan & Hiburan','mainan-hiburan',11),
 ('Jasa & Layanan','jasa-layanan',12),
 ('Perlengkapan Ibadah','perlengkapan-ibadah',13),
 ('Souvenir & Hadiah','souvenir-hadiah',14)
on conflict (slug) do nothing;
