/**
 * GET /api/seller/products — daftar katalog produk toko saya.
 * Query opsional: ?q=nama produk&status=draft|active|inactive|archived.
 * Bearer token wajib; hanya produk toko milik peminta yang dikembalikan.
 */
import type { ProductWithMeta } from '../../../utils/product-map'
import { toProductDto } from '../../../utils/product-map'
import { requireSellerStore } from '../../../utils/seller-store'

export default defineEventHandler(async (event) => {
  const { store } = await requireSellerStore(event)

  const query = getQuery(event)
  const q = (query.q as string | undefined)?.trim() ?? ''
  const status = (query.status as string | undefined)?.trim() ?? ''

  const supabase = useSupabaseServer()
  let builder = supabase
    .from('products')
    .select('*, categories(name), product_variants(*)')
    .eq('store_id', store.id)
    .order('updated_at', { ascending: false })
    .limit(100)
  if (status) builder = builder.eq('status', status)
  if (q) builder = builder.ilike('name', `%${q}%`)

  const { data, error } = await builder
  if (error) {
    throw createError({ statusCode: 500, statusMessage: 'BUSINESS_RULE', message: error.message })
  }

  return {
    products: (data as ProductWithMeta[]).map(row => toProductDto(row)),
  }
})
