/**
 * Helper auth server — garis keamanan yang sesungguhnya (middleware klien
 * hanya kenyamanan navigasi). Setiap endpoint seller:
 *   1. wajib Bearer access token dari sesi Supabase klien;
 *   2. identitas diverifikasi supabase.auth.getUser(token) — bukan dari body;
 *   3. peran seller dipastikan server-side (service key) sebelum mutasi.
 */
import type { H3Event } from 'h3'
import type { User } from '@supabase/supabase-js'

export interface AuthContext {
  user: User
  userId: string
  email: string | null
}

/** Verifikasi Bearer token → identitas pengguna. 401 bila tidak sah. */
export async function requireUser(event: H3Event): Promise<AuthContext> {
  const header = getHeader(event, 'authorization') || ''
  const token = header.startsWith('Bearer ') ? header.slice(7).trim() : ''
  if (!token) {
    throw createError({ statusCode: 401, statusMessage: 'UNAUTHENTICATED', message: 'Sesi tidak ditemukan — masuk kembali' })
  }
  const supabase = useSupabaseServer()
  const { data, error } = await supabase.auth.getUser(token)
  if (error || !data.user) {
    throw createError({ statusCode: 401, statusMessage: 'UNAUTHENTICATED', message: 'Token tidak valid atau kedaluwarsa' })
  }
  return { user: data.user, userId: data.user.id, email: data.user.email ?? null }
}

/** Pastikan baris profiles ada (fallback bila trigger bootstrap belum jalan). */
export async function ensureProfile(ctx: AuthContext, fullName?: string): Promise<void> {
  const supabase = useSupabaseServer()
  const existing = await supabase.from('profiles').select('id').eq('id', ctx.userId).maybeSingle()
  if (existing.data) return
  const insert = await supabase.from('profiles').insert({
    id: ctx.userId,
    full_name: fullName ?? (ctx.user.user_metadata?.full_name as string | undefined) ?? null,
    email: ctx.email,
  })
  if (insert.error) {
    throw createError({ statusCode: 500, statusMessage: 'BUSINESS_RULE', message: `Gagal menyiapkan profil: ${insert.error.message}` })
  }
}

/** Tambahkan peran seller ke user_roles (idempotent). */
export async function ensureSellerRole(userId: string): Promise<void> {
  const supabase = useSupabaseServer()
  const existing = await supabase
    .from('user_roles')
    .select('id')
    .eq('user_id', userId)
    .eq('role', 'seller')
    .maybeSingle()
  if (existing.data) return
  const insert = await supabase.from('user_roles').insert({ user_id: userId, role: 'seller' })
  if (insert.error) {
    throw createError({ statusCode: 500, statusMessage: 'BUSINESS_RULE', message: `Gagal menetapkan peran seller: ${insert.error.message}` })
  }
}
