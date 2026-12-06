<template>
  <div class="min-h-screen bg-neutral-50">
    <aside class="fixed inset-y-0 left-0 hidden w-60 flex-col border-r border-neutral-200 bg-white md:flex">
      <NuxtLink
        to="/"
        class="flex h-14 items-center gap-2 border-b border-neutral-200 px-4"
      >
        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-brand-600 text-sm font-bold text-white">U</span>
        <span class="text-sm font-bold tracking-tight text-neutral-900">UMKM.ID <span class="font-normal text-neutral-400">Seller</span></span>
      </NuxtLink>
      <nav class="flex-1 space-y-1 px-2 py-3">
        <NuxtLink
          to="/seller"
          class="flex items-center gap-2 rounded-lg px-3 py-2 text-sm font-semibold text-white bg-brand-600"
        >
          <span class="i-lucide-layout-dashboard" /> Beranda
        </NuxtLink>
        <div
          v-for="item in [
            { label: 'Produk', icon: 'i-lucide-package' },
            { label: 'Pesanan', icon: 'i-lucide-shopping-bag' },
            { label: 'Tema Toko', icon: 'i-lucide-palette' },
            { label: 'Wallet Ongkir', icon: 'i-lucide-wallet' },
            { label: 'Pengaturan', icon: 'i-lucide-settings' },
          ]"
          :key="item.label"
          class="flex items-center justify-between rounded-lg px-3 py-2 text-sm text-neutral-500"
        >
          <span class="flex items-center gap-2">
            <span :class="item.icon" /> {{ item.label }}
          </span>
          <span class="rounded-full bg-neutral-100 px-1.5 py-0.5 text-[10px] font-semibold text-neutral-400">Segera</span>
        </div>
      </nav>
      <div class="border-t border-neutral-200 p-3">
        <p class="truncate px-1 text-xs text-neutral-500">
          {{ user?.email || '—' }}
        </p>
        <button
          class="mt-2 flex w-full items-center gap-2 rounded-lg px-3 py-2 text-sm text-neutral-600 hover:bg-neutral-100"
          @click="onLogout"
        >
          <span class="i-lucide-log-out" /> Keluar
        </button>
      </div>
    </aside>

    <div class="md:pl-60">
      <header class="sticky top-0 z-10 flex h-14 items-center justify-between border-b border-neutral-200 bg-white px-4 sm:px-6">
        <p class="text-sm font-bold text-neutral-900">
          Dashboard Penjual
        </p>
        <div class="flex items-center gap-2">
          <PEAvatar
            :text="initials"
            size="sm"
          />
        </div>
      </header>
      <main class="mx-auto w-full max-w-6xl px-4 pb-16 pt-6 sm:px-6">
        <slot />
      </main>
    </div>
  </div>
</template>

<script setup lang="ts">
/** Kerangka dashboard seller: sidebar terang, band aktif merah brand. */
const { user, ensureReady, signOut } = useAuth()
const toast = usePEToast()

onMounted(() => { ensureReady() })

const initials = computed(() =>
  (user.value?.user_metadata?.full_name as string | undefined || user.value?.email || 'S')
    .split(' ').map(p => p[0]).slice(0, 2).join('').toUpperCase())

async function onLogout() {
  await signOut()
  toast.info('Anda telah keluar')
}
</script>
