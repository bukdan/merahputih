/**
 * GET /api/seller/products/:id — detail satu produk untuk form edit.
 */
import type { ProductWithMeta } from '../../../utils/product-map'
import { toProductDetailDto } from '../../../utils/product-map'
import { requireSellerStore } from '../../../utils/seller-store'

export default defineEventHandler(async (event) => {
  const { store } = await requireSellerStore(event)
  const id = getRouterParam(event, 'id') ?? ''
  if (!/^[0-9a-f-]{36}$/i.test(id)) {
    throw createError({ statusCode: 400, statusMessage: 'BUSINESS_RULE', message: 'ID produk tidak valid' })
  }

  const supabase = useSupabaseServer()
  const { data, error } = await supabase
    .from('products')
    .select('*, categories(name), product_variants(*)')
    .eq('id', id)
    .eq('store_id', store.id)
    .order('created_at', { referencedTable: 'product_variants', ascending: true })
    .maybeSingle()
  if (error) {
    throw createError({ statusCode: 500, statusMessage: 'BUSINESS_RULE', message: error.message })
  }
  if (!data) {
    throw createError({ statusCode: 404, statusMessage: 'NOT_FOUND', message: 'Produk tidak ditemukan' })
  }

  return { product: toProductDetailDto(data as ProductWithMeta) }
})
