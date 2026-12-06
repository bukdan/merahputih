/**
 * Skema Zod UMKM.ID — nama field mengikuti kolom database (snake_case)
 * sehingga payload tervalidasi siap kirim ke /api tanpa pemetaan ulang.
 */
import { z } from 'zod'

const SLUG_RE = /^[a-z0-9][a-z0-9-]{2,49}$/

export const storeCreateSchema = z.object({
  store_name: z.string().trim().min(3, 'Nama toko minimal 3 karakter').max(80, 'Nama toko maksimal 80 karakter'),
  slug: z.string().trim().toLowerCase().regex(SLUG_RE, 'Slug 3-50 karakter: huruf kecil, angka, tanda hubung; tanpa awalan tanda hubung'),
  description: z.string().trim().max(500, 'Deskripsi maksimal 500 karakter').optional().or(z.literal('')),
  province_id: z.string().uuid('Pilih provinsi'),
  city_id: z.string().uuid('Pilih kota/kabupaten'),
  address_detail: z.string().trim().min(5, 'Alamat lengkap minimal 5 karakter').max(255),
  phone: z.string().trim().regex(/^(\+62|62|0)8\d{7,12}$/, 'Nomor HP Indonesia, contoh: 081234567890'),
  theme_slug: z.enum(['umkm-classic', 'umkm-modern', 'umkm-minimal', 'umkm-bold'], { message: 'Pilih salah satu tema toko' }),
})

export type StoreCreateInput = z.infer<typeof storeCreateSchema>

/** Schema register — field auth + metadata profil (full_name/phone masuk raw_user_meta_data). */
export const registerSchema = z.object({
  full_name: z.string().trim().min(3, 'Nama lengkap minimal 3 karakter').max(80),
  email: z.string().trim().email('Format email tidak valid'),
  phone: z.string().trim().regex(/^(\+62|62|0)8\d{7,12}$/, 'Nomor HP Indonesia, contoh: 081234567890'),
  password: z.string().min(8, 'Password minimal 8 karakter').max(72, 'Password maksimal 72 karakter'),
})

export type RegisterInput = z.infer<typeof registerSchema>

export const loginSchema = z.object({
  email: z.string().trim().email('Format email tidak valid'),
  password: z.string().min(1, 'Password wajib diisi'),
})

export type LoginInput = z.infer<typeof loginSchema>
