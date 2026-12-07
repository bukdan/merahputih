/**
 * DELETE /api/seller/products/:id — arsipkan produk (F4).
 * Marketplace memakai soft delete: status → archived, data tetap ada
 * untuk riwayat pesanan; produk tidak lagi bisa dicari pembeli.
 */
import { requireSellerStore } from '../../../utils/seller-store'

export default defineEventHandler(async (event) => {
  const { store } = await requireSellerStore(event)
  const id = getRouterParam(event, 'id') ?? ''
  if (!/^[0-9a-f-]{36}$/i.test(id)) {
    throw createError({ statusCode: 400, statusMessage: 'BUSINESS_RULE', message: 'ID produk tidak valid' })
  }

  const supabase = useSupabaseServer()
  const update = await supabase
    .from('products')
    .update({ status: 'archived' })
    .eq('id', id)
    .eq('store_id', store.id)
    .select('id')
    .maybeSingle()
  if (update.error) {
    throw createError({ statusCode: 500, statusMessage: 'BUSINESS_RULE', message: update.error.message })
  }
  if (!update.data) {
    throw createError({ statusCode: 404, statusMessage: 'NOT_FOUND', message: 'Produk tidak ditemukan' })
  }

  return { ok: true }
})
