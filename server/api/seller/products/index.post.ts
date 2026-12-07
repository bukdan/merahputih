/**
 * POST /api/seller/products — buat produk baru (F4).
 * Produk simple dibuat bersama SATU varian "Standar" tempat harga & stok
 * hidup (struktur database 0001). Gagal varian → produk ikut dihapus agar
 * tidak ada produk tanpa harga.
 */
import { productCreateSchema } from '#shared/schemas/product.schema'
import { requireSellerStore, uniqueProductSlug } from '../../../utils/seller-store'

export default defineEventHandler(async (event) => {
  const body = await readBody(event)
  const parsed = productCreateSchema.safeParse(body)
  if (!parsed.success) {
    throw createError({
      statusCode: 422,
      statusMessage: 'BUSINESS_RULE',
      message: parsed.error.issues.map(i => i.message).join('; '),
    })
  }
  const input = parsed.data
  const { store } = await requireSellerStore(event)
  const supabase = useSupabaseServer()

  const slug = await uniqueProductSlug(store.id, input.name)

  const insert = await supabase
    .from('products')
    .insert({
      store_id: store.id,
      category_id: input.category_id || null,
      name: input.name,
      slug,
      description: input.description || null,
      sku: input.sku || null,
      condition: input.condition,
      weight_gram: input.weight_gram,
      status: input.status,
      published_at: input.status === 'active' ? new Date().toISOString() : null,
    })
    .select('id')
    .single()
  if (insert.error) {
    const raw = insert.error.message
    const msg = raw.includes('violates foreign key')
      ? 'Kategori tidak ditemukan — pilih kategori dari daftar'
      : raw.includes('duplicate key')
        ? 'SKU sudah dipakai produk lain di toko ini — ganti SKU'
        : `Gagal membuat produk: ${raw}`
    throw createError({ statusCode: 400, statusMessage: 'BUSINESS_RULE', message: msg })
  }

  const variantInsert = await supabase
    .from('product_variants')
    .insert({
      product_id: insert.data.id,
      variant_name: 'Standar',
      price: input.price,
      compare_at_price: input.compare_at_price && input.compare_at_price > 0 ? input.compare_at_price : null,
      stock_quantity: input.stock_quantity,
    })
    .select('id')
    .single()
  if (variantInsert.error) {
    await supabase.from('products').delete().eq('id', insert.data.id)
    throw createError({ statusCode: 400, statusMessage: 'BUSINESS_RULE', message: `Gagal menyimpan harga: ${variantInsert.error.message}` })
  }

  return { id: insert.data.id }
})
