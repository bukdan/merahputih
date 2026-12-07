/**
 * Helper toko seller di server — setiap endpoint katalog butuh baris stores
 * milik pemilik JWT; penolakan berbentuk 409 agar UI mengarah ke onboarding.
 */
import type { H3Event } from 'h3'
import type { StoreRow } from '#shared/types/umkm'
import { requireUser, type AuthContext } from './auth'

export interface SellerContext extends AuthContext {
  store: StoreRow
}

/** Autentikasi + pastikan peminta punya toko. 401 tanpa sesi, 409 tanpa toko. */
export async function requireSellerStore(event: H3Event): Promise<SellerContext> {
  const ctx = await requireUser(event)
  const supabase = useSupabaseServer()
  const query = await supabase
    .from('stores')
    .select('*')
    .eq('owner_user_id', ctx.userId)
    .maybeSingle()
  if (query.error) {
    throw createError({ statusCode: 500, statusMessage: 'BUSINESS_RULE', message: query.error.message })
  }
  const store = query.data as StoreRow | null
  if (!store) {
    throw createError({ statusCode: 409, statusMessage: 'BUSINESS_RULE', message: 'Anda belum memiliki toko — lengkapi onboarding terlebih dahulu' })
  }
  return { ...ctx, store }
}

/** Slug produk dari nama + suffix angka bila bentrok di toko yang sama. */
export async function uniqueProductSlug(storeId: string, name: string): Promise<string> {
  const supabase = useSupabaseServer()
  let slug = name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 50)
  if (!slug) slug = 'produk'
  for (let attempt = 0; attempt < 5; attempt += 1) {
    const taken = await supabase
      .from('products')
      .select('id')
      .eq('store_id', storeId)
      .eq('slug', slug)
      .maybeSingle()
    if (!taken.data) return slug
    slug = `${slug.slice(0, 44)}-${Math.floor(1000 + Math.random() * 9000)}`
  }
  throw createError({ statusCode: 500, statusMessage: 'BUSINESS_RULE', message: 'Gagal membuat slug produk — coba nama lain' })
}
