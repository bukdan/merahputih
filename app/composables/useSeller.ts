/**
 * useSeller — pintu data dashboard seller di klien (pola useWorkerData).
 * Satu pintu: /api/reference (publik) dan /api/seller/** (selalu menyertakan
 * Bearer access token; otorisasi sebenarnya di server).
 */
import type { ReferenceDto, SellerSnapshot, StoreDto } from '#shared/types/umkm'
import type { StoreCreateInput } from '#shared/schemas/onboarding.schema'
import { useAuth } from './useAuth'

function authHeaders(token: string | undefined): Record<string, string> {
  return token ? { Authorization: `Bearer ${token}` } : {}
}

export function useSeller() {
  const { supabase } = useAuth()
  const reference = useState<ReferenceDto | null>('umkm-reference', () => null)

  /** Data referensi onboarding — kota + tema (publik). */
  async function fetchReference(force = false): Promise<ReferenceDto | null> {
    if (reference.value && !force) return reference.value
    try {
      reference.value = await $fetch<ReferenceDto>('/api/reference')
    } catch {
      reference.value = null
    }
    return reference.value
  }

  async function accessToken(): Promise<string | undefined> {
    const { data } = await supabase.auth.getSession()
    return data.session?.access_token
  }

  /** Buat toko dari onboarding; 401 → arahkan login. */
  async function createStore(input: StoreCreateInput): Promise<{ ok: boolean, store?: StoreDto, message?: string }> {
    const token = await accessToken()
    if (!token) return { ok: false, message: 'UNAUTHENTICATED' }
    try {
      const res = await $fetch<{ store: StoreDto }>('/api/seller/store', {
        method: 'POST',
        headers: authHeaders(token),
        body: input,
      })
      return { ok: true, store: res.store }
    } catch (error: unknown) {
      const err = error as { statusCode?: number, message?: string }
      if (err.statusCode === 401) return { ok: false, message: 'UNAUTHENTICATED' }
      return { ok: false, message: err.message ?? 'Gagal membuat toko' }
    }
  }

  /** Aktifkan toko (draft → active). */
  async function activateStore(): Promise<{ ok: boolean, message?: string }> {
    const token = await accessToken()
    if (!token) return { ok: false, message: 'UNAUTHENTICATED' }
    try {
      await $fetch('/api/seller/store/activate', { method: 'POST', headers: authHeaders(token) })
      return { ok: true }
    } catch (error: unknown) {
      const err = error as { statusCode?: number, message?: string }
      return { ok: false, message: err.message ?? 'Gagal mengaktifkan toko' }
    }
  }

  /** Snapshot dashboard seller. */
  async function fetchSnapshot(): Promise<SellerSnapshot | null> {
    const token = await accessToken()
    if (!token) return null
    try {
      return await $fetch<SellerSnapshot>('/api/seller/snapshot', { headers: authHeaders(token) })
    } catch {
      return null
    }
  }

  return { reference, fetchReference, createStore, activateStore, fetchSnapshot }
}
