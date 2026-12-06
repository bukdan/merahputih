/**
 * useAuth — sesi Supabase di klien (Google OAuth + email).
 * Aturan arsitektur: sesi klien hanya untuk UX dan menyertakan access_token
 * ke /api/**; keamanan sesungguhnya di server (requireUser memverifikasi JWT).
 */
import { createClient, type SupabaseClient, type User } from '@supabase/supabase-js'

let clientSingleton: SupabaseClient | null = null

/** Klien Supabase browser — publishable key, aman terekspos (RLS yang mengunci). */
export function useSupabase(): SupabaseClient {
  if (!clientSingleton) {
    const config = useRuntimeConfig()
    clientSingleton = createClient(config.public.supabaseUrl, config.public.supabaseKey, {
      auth: {
        persistSession: true,
        autoRefreshToken: true,
        detectSessionInUrl: true,
      },
    })
  }
  return clientSingleton
}

export function useAuth() {
  const supabase = useSupabase()
  const user = useState<User | null>('umkm-user', () => null)
  const ready = useState<boolean>('umkm-auth-ready', () => false)

  /** Muat sesi sekali + langganan perubahan auth (SSR-safe: hanya klien). */
  async function ensureReady(): Promise<User | null> {
    if (import.meta.server) return null
    if (ready.value) return user.value
    const { data } = await supabase.auth.getSession()
    user.value = data.session?.user ?? null
    ready.value = true
    supabase.auth.onAuthStateChange((_event, session) => {
      user.value = session?.user ?? null
    })
    return user.value
  }

  /** Daftar dengan Google — lewat OAuth Supabase; kembali ke /auth/callback. */
  async function signInWithGoogle(): Promise<{ ok: boolean, message?: string }> {
    const { error } = await supabase.auth.signInWithOAuth({
      provider: 'google',
      options: { redirectTo: `${window.location.origin}/auth/callback` },
    })
    if (error) {
      return {
        ok: false,
        message: error.message.includes('Provider')
          ? 'Google provider belum diaktifkan di Supabase — aktifkan di Dashboard > Authentication > Providers, atau daftar dengan email dulu.'
          : error.message,
      }
    }
    return { ok: true }
  }

  /** Daftar email+password; metadata full_name/phone dipakai trigger profiles. */
  async function signUpEmail(input: { full_name: string, email: string, phone: string, password: string }) {
    const { data, error } = await supabase.auth.signUp({
      email: input.email,
      password: input.password,
      options: {
        data: { full_name: input.full_name, phone: input.phone },
        emailRedirectTo: `${window.location.origin}/auth/callback`,
      },
    })
    return { session: data.session, needsEmailConfirm: !data.session, error: error?.message ?? null }
  }

  async function signInEmail(email: string, password: string) {
    const { data, error } = await supabase.auth.signInWithPassword({ email, password })
    return { session: data.session, error: error?.message ?? null }
  }

  async function signOut() {
    await supabase.auth.signOut()
    user.value = null
    await navigateTo('/')
  }

  return { user, ready, ensureReady, signInWithGoogle, signUpEmail, signInEmail, signOut, supabase }
}
