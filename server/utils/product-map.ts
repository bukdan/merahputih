/**
 * Mapper baris Supabase → DTO produk (camelCase) untuk UI seller.
 * Harga/stok produk simple diambil dari varian pertama yang aktif
 * (produk simple dibuat dengan satu varian "Standar").
 */
import type { ProductDetailDto, ProductDto, ProductRow, ProductVariantRow } from '#shared/types/umkm'

export type ProductWithMeta = ProductRow & {
  categories: { name: string } | null
  product_variants: ProductVariantRow[] | null
}

function firstActiveVariant(row: ProductWithMeta): ProductVariantRow | null {
  const variants = row.product_variants ?? []
  return variants.find(v => v.is_active) ?? variants[0] ?? null
}

export function toProductDto(row: ProductWithMeta): ProductDto {
  const variant = firstActiveVariant(row)
  return {
    id: row.id,
    name: row.name,
    slug: row.slug,
    description: row.description,
    sku: row.sku,
    condition: row.condition,
    status: row.status,
    moderationStatus: row.moderation_status,
    categoryId: row.category_id,
    categoryName: row.categories?.name ?? null,
    price: variant?.price ?? 0,
    compareAtPrice: variant?.compare_at_price ?? null,
    stock: variant?.stock_quantity ?? 0,
    weightGram: row.weight_gram,
    publishedAt: row.published_at,
    updatedAt: row.updated_at,
  }
}

export function toProductDetailDto(row: ProductWithMeta): ProductDetailDto {
  const variant = firstActiveVariant(row)
  return {
    ...toProductDto(row),
    storeId: row.store_id,
    variantId: variant?.id ?? null,
    variantSku: variant?.sku ?? null,
  }
}
