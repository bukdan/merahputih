/**
 * Middleware klien 'auth' — pengaman navigasi HALAMAN, bukan garis keamanan.
 * Garis keamanan sesungguhnya: requireUser() di setiap endpoint /api/seller/**.
 */
export default defineNuxtRouteMiddleware(async (to) => {
  if (import.meta.server) return
  const { ensureReady, user } = useAuth()
  await ensureReady()
  if (!user.value) {
    return navigateTo(`/login?next=${encodeURIComponent(to.fullPath)}`)
  }
})
