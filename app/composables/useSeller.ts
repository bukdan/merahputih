/**
 * useSeller — pintu data dashboard seller di klien (pola useWorkerData).
 * Satu pintu: /api/reference (publik) dan /api/seller/** (selalu menyertakan
 * Bearer access token; otorisasi sebenarnya di server).
 */
import type { ProductCreateInput } from '#shared/schemas/product.schema'
import type { ProductUpdateInput } from '#shared/schemas/product.schema'
import type { ProductDetailDto, ProductDto, ReferenceDto, SellerSnapshot, StoreDto } from '#shared/types/umkm'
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

  /* ===================== F4 — KATALOG PRODUK ===================== */

  /** Daftar produk toko; ok=false + UNAUTHENTICATED → sesi habis. */
  async function fetchProducts(params: { q?: string, status?: string } = {}): Promise<{ ok: boolean, products: ProductDto[], message?: string }> {
    const token = await accessToken()
    if (!token) return { ok: false, products: [], message: 'UNAUTHENTICATED' }
    try {
      const res = await $fetch<{ products: ProductDto[] }>('/api/seller/products', {
        headers: authHeaders(token),
        params: { q: params.q || undefined, status: params.status || undefined },
      })
      return { ok: true, products: res.products }
    } catch (error: unknown) {
      const err = error as { statusCode?: number, message?: string }
      return { ok: false, products: [], message: err.message ?? 'Gagal memuat produk' }
    }
  }

  /** Detail satu produk untuk form edit. */
  async function fetchProduct(id: string): Promise<{ ok: boolean, product?: ProductDetailDto, message?: string }> {
    const token = await accessToken()
    if (!token) return { ok: false, message: 'UNAUTHENTICATED' }
    try {
      const res = await $fetch<{ product: ProductDetailDto }>(`/api/seller/products/${id}`, { headers: authHeaders(token) })
      return { ok: true, product: res.product }
    } catch (error: unknown) {
      const err = error as { statusCode?: number, message?: string }
      return { ok: false, message: err.message ?? 'Gagal memuat produk' }
    }
  }

  /** Buat produk baru (produk + varian Standar di server). */
  async function createProduct(input: ProductCreateInput): Promise<{ ok: boolean, id?: string, message?: string }> {
    const token = await accessToken()
    if (!token) return { ok: false, message: 'UNAUTHENTICATED' }
    try {
      const res = await $fetch<{ id: string }>('/api/seller/products', {
        method: 'POST',
        headers: authHeaders(token),
        body: input,
      })
      return { ok: true, id: res.id }
    } catch (error: unknown) {
      const err = error as { statusCode?: number, message?: string }
      return { ok: false, message: err.message ?? 'Gagal membuat produk' }
    }
  }

  /** Perbarui produk + varian Standar. */
  async function updateProduct(id: string, input: ProductUpdateInput): Promise<{ ok: boolean, message?: string }> {
    const token = await accessToken()
    if (!token) return { ok: false, message: 'UNAUTHENTICATED' }
    try {
      await $fetch(`/api/seller/products/${id}`, {
        method: 'PUT',
        headers: authHeaders(token),
        body: input,
      })
      return { ok: true }
    } catch (error: unknown) {
      const err = error as { statusCode?: number, message?: string }
      return { ok: false, message: err.message ?? 'Gagal memperbarui produk' }
    }
  }

  /** Arsipkan produk (soft delete — status → archived). */
  async function archiveProduct(id: string): Promise<{ ok: boolean, message?: string }> {
    const token = await accessToken()
    if (!token) return { ok: false, message: 'UNAUTHENTICATED' }
    try {
      await $fetch(`/api/seller/products/${id}`, { method: 'DELETE', headers: authHeaders(token) })
      return { ok: true }
    } catch (error: unknown) {
      const err = error as { statusCode?: number, message?: string }
      return { ok: false, message: err.message ?? 'Gagal mengarsipkan produk' }
    }
  }

  return {
    reference,
    fetchReference,
    createStore,
    activateStore,
    fetchSnapshot,
    fetchProducts,
    fetchProduct,
    createProduct,
    updateProduct,
    archiveProduct,
  }
}
