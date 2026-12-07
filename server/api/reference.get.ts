/**
 * GET /api/reference — data referensi publik untuk form onboarding & katalog:
 * kota (join provinsi), tema toko aktif, kategori produk, dan daftar slug
 * reserved (agar form bisa memvalidasi slug sebelum kirim).
 * Baca publik — service key di server, tetap satu pintu data.
 */
import type { CategoryDto, CityDto, ReferenceDto, ThemeDto } from '#shared/types/umkm'

export default defineEventHandler(async () => {
  const supabase = useSupabaseServer()

  const [citiesQuery, themesQuery, categoriesQuery, reservedQuery] = await Promise.all([
    supabase
      .from('cities')
      .select('id, code, name, province_id, provinces(name)')
      .eq('is_active', true)
      .order('code'),
    supabase
      .from('store_themes')
      .select('slug, name, description, configuration')
      .eq('is_active', true)
      .order('created_at'),
    supabase
      .from('categories')
      .select('id, name, slug')
      .eq('is_active', true)
      .is('parent_id', null)
      .order('sort_order'),
    supabase.from('reserved_store_slugs').select('slug'),
  ])

  if (citiesQuery.error || themesQuery.error || categoriesQuery.error || reservedQuery.error) {
    const msg = citiesQuery.error?.message ?? themesQuery.error?.message ?? categoriesQuery.error?.message ?? reservedQuery.error?.message ?? 'unknown'
    throw createError({ statusCode: 500, statusMessage: 'BUSINESS_RULE', message: `Gagal memuat referensi: ${msg}` })
  }

  const cities: CityDto[] = (citiesQuery.data as unknown as Array<{ id: string, code: string, name: string, province_id: string, provinces: { name: string } | null }>)
    .map(c => ({
      id: c.id,
      code: c.code,
      name: c.name,
      provinceId: c.province_id,
      provinceName: c.provinces?.name ?? '',
    }))
  const themes: ThemeDto[] = (themesQuery.data as ThemeDto[]).map(t => ({
    slug: t.slug,
    name: t.name,
    description: t.description ?? '',
    configuration: t.configuration ?? {},
  }))
  const categories: CategoryDto[] = (categoriesQuery.data as CategoryDto[]).map(c => ({
    id: c.id,
    name: c.name,
    slug: c.slug,
  }))
  const dto: ReferenceDto = {
    cities,
    themes,
    categories,
    reservedSlugs: (reservedQuery.data ?? []).map(r => r.slug),
  }
  return dto
})
