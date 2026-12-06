/**
 * POST /api/seller/store — onboarding penjual (pintu data tunggal).
 * Satu transaksi logis server-side: profil → peran seller → toko →
 * pengaturan → wallet (saldo 0) → tema. Klien TIDAK menulis tabel ini
 * langsung; service key bekerja di server dengan validasi zod di depan.
 */
import { storeCreateSchema } from '#shared/schemas/onboarding.schema'
import { ensureProfile, ensureSellerRole, requireUser } from '../../utils/auth'

function slugify(name: string): string {
  return name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 50)
}

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const parsed = storeCreateSchema.safeParse(body)
  if (!parsed.success) {
    throw createError({
      statusCode: 422,
      statusMessage: 'BUSINESS_RULE',
      message: parsed.error.issues.map(i => i.message).join('; '),
    })
  }
  const input = parsed.data
  const ctx = await requireUser(event)
  await ensureProfile(ctx)
  await ensureSellerRole(ctx.userId)

  const supabase = useSupabaseServer()

  // Satu owner = satu toko (stores.owner_user_id unique).
  const existingStore = await supabase
    .from('stores')
    .select('id, slug, store_name')
    .eq('owner_user_id', ctx.userId)
    .maybeSingle()
  if (existingStore.data) {
    throw createError({ statusCode: 409, statusMessage: 'DUPLICATE', message: 'Anda sudah memiliki toko — lanjut ke dashboard' })
  }

  // Slug unik + bukan slug reserved (trigger DB juga menjaga; cek di sini
  // agar pesan error jelas dan angka suffix otomatis bila bentrok).
  const reserved = await supabase.from('reserved_store_slugs').select('slug')
  const reservedSet = new Set((reserved.data ?? []).map(r => r.slug))
  let slug = input.slug
  for (let attempt = 0; attempt < 5; attempt += 1) {
    if (reservedSet.has(slug)) {
      slug = `${slug}-${Math.floor(1000 + Math.random() * 9000)}`
      continue
    }
    const taken = await supabase.from('stores').select('id').eq('slug', slug).maybeSingle()
    if (!taken.data) break
    slug = `${slug}-${Math.floor(1000 + Math.random() * 9000)}`
  }

  const theme = await supabase
    .from('store_themes')
    .select('id')
    .eq('slug', input.theme_slug)
    .eq('is_active', true)
    .maybeSingle()
  if (!theme.data) {
    throw createError({ statusCode: 422, statusMessage: 'BUSINESS_RULE', message: 'Tema tidak ditemukan' })
  }

  const insert = await supabase
    .from('stores')
    .insert({
      owner_user_id: ctx.userId,
      store_name: input.store_name,
      slug,
      description: input.description || null,
      email: ctx.email,
      phone: input.phone,
      province_id: input.province_id,
      city_id: input.city_id,
      address_detail: input.address_detail,
      store_status: 'draft',
      verification_status: 'pending',
    })
    .select('id, store_name, slug, store_status, verification_status')
    .single()
  if (insert.error) {
    const msg = insert.error.message.includes('Slug toko tidak tersedia')
      ? 'Slug tidak tersedia (slug reserved sistem) — ganti slug'
      : `Gagal membuat toko: ${insert.error.message}`
    throw createError({ statusCode: 400, statusMessage: 'BUSINESS_RULE', message: msg })
  }
  const store = insert.data

  // Pengaturan toko default.
  await supabase.from('store_settings').insert({ store_id: store.id })
  // Wallet pengiriman: dibuat server, saldo 0, ledger append-only (tanpa klien).
  await supabase.from('shipping_wallets').insert({ store_id: store.id })
  // Tema awal pilihan seller.
  await supabase.from('store_theme_assignments').insert({ store_id: store.id, theme_id: theme.data.id })

  // Reset slug kosong oleh suffix otomatis: kirim slug final ke UI.
  return {
    store: {
      id: store.id,
      storeName: store.store_name,
      slug: store.slug,
      storeStatus: store.store_status,
      verificationStatus: store.verification_status,
    },
  }
})
