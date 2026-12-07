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
        <template v-for="item in navItems" :key="item.label">
          <NuxtLink
            v-if="item.to"
            :to="item.to"
            :class="navClass(item.active)"
          >
            <span class="flex items-center gap-2">
              <span :class="item.icon" /> {{ item.label }}
            </span>
          </NuxtLink>
          <div
            v-else
            class="cursor-not-allowed"
            :class="navClass(false)"
          >
            <span class="flex items-center gap-2">
              <span :class="item.icon" /> {{ item.label }}
            </span>
            <span class="rounded-full bg-neutral-100 px-1.5 py-0.5 text-[10px] font-semibold text-neutral-400">Segera</span>
          </div>
        </template>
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
            :alt="displayName"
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
const route = useRoute()

onMounted(() => { ensureReady() })

/** Menu seller: Produk hidup di F4; sisanya menyusul (Segera). */
const navItems = computed(() => [
  { label: 'Beranda', icon: 'i-lucide-layout-dashboard', to: '/seller', active: route.path === '/seller' },
  { label: 'Produk', icon: 'i-lucide-package', to: '/seller/produk', active: route.path.startsWith('/seller/produk') },
  { label: 'Pesanan', icon: 'i-lucide-shopping-bag', to: undefined, active: false },
  { label: 'Tema Toko', icon: 'i-lucide-palette', to: undefined, active: false },
  { label: 'Wallet Ongkir', icon: 'i-lucide-wallet', to: undefined, active: false },
  { label: 'Pengaturan', icon: 'i-lucide-settings', to: undefined, active: false },
])

function navClass(active: boolean): string {
  return [
    'flex items-center justify-between rounded-lg px-3 py-2 text-sm font-semibold transition-colors',
    active ? 'bg-brand-600 text-white' : 'text-neutral-600 hover:bg-neutral-100',
  ].join(' ')
}

const displayName = computed(() =>
  (user.value?.user_metadata?.full_name as string | undefined) || user.value?.email || 'Seller')

async function onLogout() {
  await signOut()
  toast.info('Anda telah keluar')
}
</script>
