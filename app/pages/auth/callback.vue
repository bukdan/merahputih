<script setup lang="ts">
/**
 * /auth/callback — titik kembali OAuth (PKCE/implicit Supabase).
 * detectSessionInUrl pada klien menukar code dengan sesi; halaman ini
 * menunggu sesi, menangani error param, lalu mengarahkan ke tujuan.
 */
definePageMeta({ layout: 'default' })
useHead({ title: 'Memproses masuk… — UMKM.ID' })

const route = useRoute()
const { ensureReady, user } = useAuth()

const errorMessage = ref<string | null>(null)

onMounted(async () => {
  // OAuth error dari Supabase (mis. provider gagal, akses ditolak).
  if (route.query.error) {
    errorMessage.value = String(route.query.error_description || route.query.error)
    return
  }
  // Tunggu sesi terbentuk (maks ~8 detik, polling 500 ms).
  for (let i = 0; i < 16; i += 1) {
    const current = await ensureReady()
    if (current) break
    await new Promise(r => setTimeout(r, 500))
  }
  if (user.value) {
    navigateTo((route.query.next as string) || '/seller')
  }
  else {
    errorMessage.value = 'Sesi tidak terbentuk — coba masuk kembali.'
  }
})
</script>

<template>
  <div class="mx-auto max-w-md py-16 text-center space-y-4">
    <template v-if="errorMessage">
      <span class="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-error-50 text-2xl text-error-600 i-lucide-circle-x" />
      <h1 class="text-lg font-bold text-neutral-900">
        Masuk gagal
      </h1>
      <p class="text-sm text-neutral-600">
        {{ errorMessage }}
      </p>
      <PEButton
        label="Kembali ke halaman masuk"
        variant="outline"
        to="/login"
      />
    </template>
    <template v-else>
      <span class="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-brand-50 text-2xl text-brand-600 i-lucide-loader-circle animate-spin" />
      <h1 class="text-lg font-bold text-neutral-900">
        Memproses masuk…
      </h1>
      <p class="text-sm text-neutral-600">
        Menghubungkan akun Anda dengan UMKM.ID.
      </p>
    </template>
  </div>
</template>
