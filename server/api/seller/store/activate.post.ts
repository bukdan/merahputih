/**
 * POST /api/seller/store/activate — aktifkan toko (draft → active).
 * Guard transisi dipusatkan: hanya draft yang boleh aktif; keputusan
 * keamanan di server, bukan di tombol UI.
 */
import { requireUser } from '../../../utils/auth'

export default defineEventHandler(async (event) => {
  const ctx = await requireUser(event)
  const supabase = useSupabaseServer()

  const store = await supabase
    .from('stores')
    .select('id, store_name, slug, store_status')
    .eq('owner_user_id', ctx.userId)
    .maybeSingle()
  if (!store.data) {
    throw createError({ statusCode: 404, statusMessage: 'NOT_FOUND', message: 'Toko belum dibuat — selesaikan onboarding' })
  }
  if (store.data.store_status !== 'draft') {
    throw createError({ statusCode: 409, statusMessage: 'INVALID_TRANSITION', message: `Toko berstatus ${store.data.store_status} — tidak bisa diaktifkan` })
  }

  const update = await supabase
    .from('stores')
    .update({ store_status: 'active', published_at: new Date().toISOString() })
    .eq('id', store.data.id)
    .eq('store_status', 'draft') // guard optimis second-hand
    .select('id, store_status, published_at')
    .single()
  if (update.error) {
    throw createError({ statusCode: 400, statusMessage: 'BUSINESS_RULE', message: `Gagal mengaktifkan toko: ${update.error.message}` })
  }
  return { store: { id: update.data.id, storeStatus: update.data.store_status } }
})
