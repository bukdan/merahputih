/**
 * Klien Supabase sisi SERVER (Nitro) — satu-satunya tempat klien Supabase
 * boleh hidup (pola pranuxt, standar data bagian 4):
 *
 * - "API route adalah satu-satunya pintu data" — komponen UI TIDAK memanggil
 *   klien ini; semua akses lewat /api/**.
 * - Secret key (sb_secret_*) hanya di runtimeConfig privat — tidak pernah
 *   masuk client bundle. Bila kosong, fallback ke publishable key
 *   (queries tetap terkunci RLS).
 */
import { createClient, type SupabaseClient } from '@supabase/supabase-js'

let cachedClient: SupabaseClient | null = null

/** Klien Supabase server-side dengan secret key bila tersedia. */
export function useSupabaseServer(): SupabaseClient {
  if (cachedClient) return cachedClient
  const config = useRuntimeConfig()
  const url = config.public.supabaseUrl
  const key = config.supabaseSecretKey || config.public.supabaseKey
  if (!url || !key) {
    throw new Error('Konfigurasi Supabase belum lengkap — isi SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY/SECRET_KEY di .env')
  }
  cachedClient = createClient(url, key, {
    auth: { persistSession: false, autoRefreshToken: false },
  })
  return cachedClient
}
