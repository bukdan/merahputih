<script setup lang="ts">
/**
 * Dashboard Seller — beranda penjual (pola snapshot):
 * profil + toko + wallet + statistik + pesanan terbaru dari SATU endpoint
 * GET /api/seller/snapshot. Belum punya toko → otomatis ke onboarding.
 */
definePageMeta({ layout: 'seller', middleware: 'auth' })
useHead({ title: 'Dashboard Penjual — UMKM.ID' })

import type { SellerSnapshot } from '#shared/types/umkm'

const { fetchSnapshot, activateStore } = useSeller()
const toast = usePEToast()

const snapshot = useState<SellerSnapshot | null>('umkm-seller-snapshot', () => null)
const loading = ref(true)
const activating = ref(false)

onMounted(async () => {
  const data = await fetchSnapshot()
  if (!data) {
    navigateTo('/login?next=/seller')
    return
  }
  snapshot.value = data
  if (!data.store) {
    navigateTo('/seller/onboarding')
    return
  }
  loading.value = false
})

async function onActivate() {
  activating.value = true
  const res = await activateStore()
  activating.value = false
  if (res.ok) {
    toast.success('Toko aktif', 'Toko Anda kini tampil di marketplace dengan status Aktif.')
    snapshot.value = await fetchSnapshot()
  }
  else {
    toast.error('Gagal mengaktifkan toko', res.message)
  }
}

function onNewProduct() {
  navigateTo('/seller/produk/baru')
}

const checklist = computed(() => {
  const s = snapshot.value
  if (!s?.store) return []
  return [
    {
      done: s.store.storeStatus === 'active',
      title: 'Aktifkan toko',
      desc: 'Toko berstatus draf hanya terlihat oleh Anda — aktifkan agar tampil di marketplace.',
      action: 'onActivate' as const,
    },
    {
      done: (s.stats?.productCount ?? 0) > 0,
      title: 'Tambah produk pertama',
      desc: 'Daftarkan produk di katalog agar pembeli bisa menemukan toko Anda.',
      action: 'onNewProduct' as const,
    },
    {
      done: false,
      title: 'Verifikasi toko (KYC)',
      desc: 'Unggah dokumen usaha untuk naik ke status Terverifikasi dan buka fitur pencairan.',
      action: null,
    },
  ]
})
</script>

<template>
  <div class="space-y-5">
    <div
      v-if="loading"
      class="grid gap-4 sm:grid-cols-3"
    >
      <div
        v-for="i in 3"
        :key="i"
        class="h-28 animate-pulse rounded-xl bg-neutral-200"
      />
    </div>

    <template v-else-if="snapshot?.store">
      <!-- Sapaan + status toko -->
      <div class="flex flex-wrap items-start justify-between gap-3">
        <div>
          <h1 class="text-2xl font-bold tracking-tight text-neutral-900">
            Halo, {{ snapshot.profile.fullName }} 👋
          </h1>
          <p class="mt-1 flex flex-wrap items-center gap-2 text-sm text-neutral-600">
            <span class="font-semibold text-neutral-800">{{ snapshot.store.storeName }}</span>
            <span class="text-neutral-300">·</span>
            <code class="rounded bg-neutral-100 px-1.5 py-0.5 text-xs text-neutral-600">/toko/{{ snapshot.store.slug }}</code>
            <PEStatus
              :value="snapshot.store.storeStatus"
              entity="stores"
              size="xs"
            />
            <PEStatus
              :value="snapshot.store.verificationStatus"
              entity="kyc"
              size="xs"
            />
          </p>
        </div>
        <PEButton
          v-if="snapshot.store.storeStatus === 'draft'"
          label="Aktifkan Toko"
          icon="i-lucide-rocket"
          :loading="activating"
          @click="onActivate"
        />
      </div>

      <!-- Kartu statistik -->
      <div class="grid gap-4 sm:grid-cols-3">
        <div class="rounded-xl bg-gradient-to-br from-brand-500 to-brand-700 p-4 text-white">
          <div class="flex items-center justify-between">
            <p class="text-sm opacity-90">
              Saldo Wallet Ongkir
            </p>
            <span class="text-xl i-lucide-wallet" />
          </div>
          <p class="mt-3 text-2xl font-bold">
            {{ formatRupiah(snapshot.wallet?.availableBalance ?? 0) }}
          </p>
          <p class="mt-1 text-xs opacity-80">
            Untuk booking kurir otomatis — top up menyusul di F5
          </p>
        </div>
        <div class="rounded-xl border border-neutral-200 bg-white p-4">
          <div class="flex items-center justify-between">
            <p class="text-sm text-neutral-600">
              Produk
            </p>
            <span class="text-xl text-brand-600 i-lucide-package" />
          </div>
          <p class="mt-3 text-2xl font-bold text-neutral-900">
            {{ snapshot.stats?.productCount ?? 0 }}
          </p>
          <p class="mt-1 text-xs text-neutral-500">
            Kelola katalog di modul Produk (F4)
          </p>
        </div>
        <div class="rounded-xl border border-neutral-200 bg-white p-4">
          <div class="flex items-center justify-between">
            <p class="text-sm text-neutral-600">
              Pesanan Aktif
            </p>
            <span class="text-xl text-brand-600 i-lucide-shopping-bag" />
          </div>
          <p class="mt-3 text-2xl font-bold text-neutral-900">
            {{ snapshot.stats?.activeOrders ?? 0 }}
          </p>
          <p class="mt-1 text-xs text-neutral-500">
            Pendapatan selesai: {{ formatRupiah(snapshot.stats?.completedRevenue ?? 0) }}
          </p>
        </div>
      </div>

      <div class="grid gap-4 lg:grid-cols-2">
        <!-- Langkah berikutnya -->
        <PECard
          title="Langkah Berikutnya"
          description="Selesaikan satu per satu agar toko siap menerima pembeli."
        >
          <ul class="space-y-3">
            <li
              v-for="item in checklist"
              :key="item.title"
              class="flex items-start justify-between gap-3 rounded-lg border border-neutral-100 p-3"
              :class="item.done ? 'opacity-60' : ''"
            >
              <div class="flex items-start gap-3">
                <span
                  class="mt-0.5 flex h-6 w-6 shrink-0 items-center justify-center rounded-full text-sm"
                  :class="item.done ? 'bg-success-100 text-success-700 i-lucide-circle-check' : 'bg-neutral-100 text-neutral-500 i-lucide-circle'"
                />
                <div>
                  <p class="text-sm font-semibold text-neutral-900">
                    {{ item.title }}
                  </p>
                  <p class="text-xs leading-relaxed text-neutral-600">
                    {{ item.desc }}
                  </p>
                </div>
              </div>
              <PEButton
                v-if="!item.done && item.action === 'onActivate'"
                label="Aktifkan"
                size="xs"
                :loading="activating"
                @click="onActivate"
              />
              <PEButton
                v-else-if="!item.done && item.action === 'onNewProduct'"
                label="Tambah"
                size="xs"
                @click="onNewProduct"
              />
              <span
                v-else-if="!item.done"
                class="rounded-full bg-neutral-100 px-2 py-1 text-[10px] font-semibold text-neutral-400"
              >
                Segera
              </span>
            </li>
          </ul>
        </PECard>

        <!-- Pesanan terbaru -->
        <PECard
          title="Pesanan Terbaru"
          description="Lima pesanan terakhir toko Anda."
        >
          <div
            v-if="!snapshot.recentOrders?.length"
            class="flex flex-col items-center gap-2 py-8 text-center"
          >
            <span class="flex h-12 w-12 items-center justify-center rounded-full bg-brand-50 text-2xl text-brand-600 i-lucide-inbox" />
            <p class="text-sm font-semibold text-neutral-900">
              Belum ada pesanan
            </p>
            <p class="max-w-xs text-xs text-neutral-600">
              Setelah toko aktif dan produk ditambahkan, pesanan pembeli muncul di sini secara real-time.
            </p>
          </div>
          <ul
            v-else
            class="divide-y divide-neutral-100"
          >
            <li
              v-for="order in snapshot.recentOrders"
              :key="order.id"
              class="flex items-center justify-between gap-3 py-3"
            >
              <div>
                <p class="text-sm font-semibold text-neutral-900">
                  #{{ order.orderNumber }}
                </p>
                <p class="text-xs text-neutral-500">
                  {{ formatTanggalPanjang(order.placedAt) }}
                </p>
              </div>
              <div class="flex items-center gap-3">
                <p class="text-sm font-bold text-neutral-900">
                  {{ formatRupiah(order.grandTotal) }}
                </p>
                <PEStatus
                  :value="order.orderStatus"
                  entity="orders"
                  size="xs"
                />
              </div>
            </li>
          </ul>
        </PECard>
      </div>
    </template>
  </div>
</template>
