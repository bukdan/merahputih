/**
 * PUT /api/seller/products/:id — perbarui produk (F4).
 * Field produk dan varian "Standar" disinkronkan dalam satu handler:
 * hanya field yang dikirim yang diubah (partial update).
 */
import { productUpdateSchema } from '#shared/schemas/product.schema'
import type { ProductVariantRow } from '#shared/types/umkm'
import { requireSellerStore, uniqueProductSlug } from '../../../utils/seller-store'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const parsed = productUpdateSchema.safeParse(body)
  if (!parsed.success) {
    throw createError({
      statusCode: 422,
      statusMessage: 'BUSINESS_RULE',
      message: parsed.error.issues.map(i => i.message).join('; '),
    })
  }
  const input = parsed.data
  const { store } = await requireSellerStore(event)
  const id = getRouterParam(event, 'id') ?? ''
  if (!/^[0-9a-f-]{36}$/i.test(id)) {
    throw createError({ statusCode: 400, statusMessage: 'BUSINESS_RULE', message: 'ID produk tidak valid' })
  }

  const supabase = useSupabaseServer()

  const existing = await supabase
    .from('products')
    .select('id, slug, published_at')
    .eq('id', id)
    .eq('store_id', store.id)
    .maybeSingle()
  if (existing.error) {
    throw createError({ statusCode: 500, statusMessage: 'BUSINESS_RULE', message: existing.error.message })
  }
  if (!existing.data) {
    throw createError({ statusCode: 404, statusMessage: 'NOT_FOUND', message: 'Produk tidak ditemukan' })
  }

  const patch: Record<string, unknown> = {}
  if (input.name !== undefined) {
    patch.name = input.name
    patch.slug = await uniqueProductSlug(store.id, input.name)
  }
  if (input.category_id !== undefined) patch.category_id = input.category_id || null
  if (input.description !== undefined) patch.description = input.description || null
  if (input.sku !== undefined) patch.sku = input.sku || null
  if (input.condition !== undefined) patch.condition = input.condition
  if (input.weight_gram !== undefined) patch.weight_gram = input.weight_gram
  if (input.status !== undefined) {
    patch.status = input.status
    if (input.status === 'active') {
      patch.published_at = (existing.data as { published_at: string | null }).published_at
        ?? new Date().toISOString()
    }
  }

  if (Object.keys(patch).length > 0) {
    const update = await supabase.from('products').update(patch).eq('id', id)
    if (update.error) {
      const raw = update.error.message
      const msg = raw.includes('violates foreign key')
        ? 'Kategori tidak ditemukan — pilih kategori dari daftar'
        : raw.includes('duplicate key')
          ? 'SKU sudah dipakai produk lain di toko ini — ganti SKU'
          : `Gagal memperbarui produk: ${raw}`
      throw createError({ statusCode: 400, statusMessage: 'BUSINESS_RULE', message: msg })
    }
  }

  // Sinkronkan varian "Standar" — hanya field harga/stok yang dikirim.
  const variantPatch: Record<string, unknown> = {}
  if (input.price !== undefined) variantPatch.price = input.price
  if (input.compare_at_price !== undefined) {
    variantPatch.compare_at_price = input.compare_at_price > 0 ? input.compare_at_price : null
  }
  if (input.stock_quantity !== undefined) variantPatch.stock_quantity = input.stock_quantity

  if (Object.keys(variantPatch).length > 0) {
    const variantQuery = await supabase
      .from('product_variants')
      .select('id')
      .eq('product_id', id)
      .order('created_at', { ascending: true })
      .limit(1)
    const variant = (variantQuery.data as Pick<ProductVariantRow, 'id'>[] | null)?.[0]
    if (variant) {
      const variantUpdate = await supabase.from('product_variants').update(variantPatch).eq('id', variant.id)
      if (variantUpdate.error) {
        throw createError({ statusCode: 400, statusMessage: 'BUSINESS_RULE', message: `Gagal memperbarui harga/stok: ${variantUpdate.error.message}` })
      }
    }
    else {
      const variantInsert = await supabase.from('product_variants').insert({
        product_id: id,
        variant_name: 'Standar',
        price: (variantPatch.price as number) ?? 0,
        compare_at_price: (variantPatch.compare_at_price as number | null) ?? null,
        stock_quantity: (variantPatch.stock_quantity as number) ?? 0,
      })
      if (variantInsert.error) {
        throw createError({ statusCode: 400, statusMessage: 'BUSINESS_RULE', message: `Gagal membuat varian: ${variantInsert.error.message}` })
      }
    }
  }

  return { ok: true }
})
