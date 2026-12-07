# UMKM.ID — Marketplace UMKM Indonesia

Marketplace untuk UMKM Indonesia dengan identitas visual **merah-putih** (primary `red-600 #dc2626`) dan bahasa bentuk komponen **"daun"**: radius diagonal ditegakkan global via design token — kiri-atas & kanan-bawah membulat, kanan-atas & kiri-bawah lurus; `rounded-full` (avatar, dot) tetap bulat.

## Stack

- **Nuxt 4** + **Nuxt UI v4** + Tailwind CSS v4
- **Supabase** — auth & Postgres (client publik dipisah dari key server-only)
- **Bun** — package manager & runtime script

## Modul

| Modul | Isi | Status |
| --- | --- | --- |
| F0 — Fondasi | Design token (`app/assets/css/tokens.css`), design system komponen `PE*` (Button, Card, Form, Input, Modal, Select, Status, Table, Avatar), layout dashboard + sidebar | Selesai |
| F1 — Autentikasi | Login, register, callback auth, middleware proteksi halaman | Selesai |
| F2 — Marketplace | Landing publik | Selesai |
| F3 — Dashboard penjual | Beranda penjual (snapshot server-side), onboarding toko + aktivasi | Selesai |
| F4 — Produk | Katalog produk: seed kategori, CRUD + varian harga/stok, arsip | Selesai |

## Menjalankan

1. Salin `.env.example` → `.env`, lalu isi kredensial Supabase (URL, publishable key, secret key server-only, koneksi DB pooler).
2. `bun install`
3. `bun run dev`

## Database

- `supabase/migrations/` — migrasi skema & seed data referensi (wilayah, dsb.)
- `scripts/db-apply-umkm.cjs` — apply skema idempotent (tercatat di `_umkm_migrations`)
- `scripts/seed-supabase.ts`, `scripts/create-demo-user.cjs` — seed data & user demo
- `scripts/db-audit.ts` — audit konsistensi data

## Konvensi

- Satu sumber kebenaran warna/font/radius: `app/assets/css/tokens.css` — komponen tidak boleh hardcode warna atau radius.
- Kontrak data domain & skema validasi di `shared/` (dipakai server dan client).
- Semua kredensial hanya lewat `.env` (tidak pernah di-commit).
