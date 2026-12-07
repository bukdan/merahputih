/**
 * Skema Zod produk (F4) — nama field mengikuti kolom database (snake_case).
 * Harga & stok produk simple hidup di product_variants (varian "Standar"
 * dibuat otomatis oleh server); di sini divalidasi sebagai satu form.
 */
import { z } from 'zod'

const SKU_RE = /^[a-z0-9][a-z0-9-]{2,29}$/

/** Angka dari input HTML datang sebagai string — coerce + pesan Indonesia. */
const rupiah = z.coerce
  .number({ message: 'Harga wajib diisi angka' })
  .int('Harga harus bilangan bulat')
  .min(1, 'Harga minimal Rp 1')
  .max(999_999_999, 'Harga maksimal Rp 999.999.999')

const angkaNonNegatif = (label: string, maks: number) => z.coerce
  .number({ message: `${label} wajib diisi angka` })
  .int(`${label} harus bilangan bulat`)
  .min(0, `${label} tidak boleh negatif`)
  .max(maks, `${label} maksimal ${maks.toLocaleString('id-ID')}`)

export const productCreateSchema = z.object({
  name: z.string().trim().min(3, 'Nama produk minimal 3 karakter').max(100, 'Nama produk maksimal 100 karakter'),
  category_id: z.string().uuid('Pilih kategori produk').or(z.literal('')).optional(),
  description: z.string().trim().max(2000, 'Deskripsi maksimal 2000 karakter').optional().or(z.literal('')),
  sku: z.string().trim().toLowerCase().regex(SKU_RE, 'SKU 3-30 karakter: huruf kecil, angka, tanda hubung').optional().or(z.literal('')),
  condition: z.enum(['new', 'used'], { message: 'Pilih kondisi produk' }).default('new'),
  weight_gram: angkaNonNegatif('Berat', 100_000).default(0),
  price: rupiah,
  compare_at_price: z.coerce.number().int().min(0, 'Harga sebelum diskon tidak boleh negatif').max(999_999_999).optional(),
  stock_quantity: angkaNonNegatif('Stok', 1_000_000).default(0),
  status: z.enum(['draft', 'active'], { message: 'Pilih status produk' }).default('draft'),
})

export type ProductCreateInput = z.infer<typeof productCreateSchema>

/** Update — semua opsional; status boleh inactive (nonaktif) tambahan. */
export const productUpdateSchema = productCreateSchema.partial().extend({
  status: z.enum(['draft', 'active', 'inactive'], { message: 'Pilih status produk' }).optional(),
})

export type ProductUpdateInput = z.infer<typeof productUpdateSchema>
