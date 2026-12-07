<script setup lang="ts">
/**
 * Katalog Produk (F4) — daftar produk toko dengan pencarian, filter status,
 * dan arsip (soft delete) lewat PEModal konfirmasi.
 */
import type { ProductDto } from '#shared/types/umkm'
import type { TableColumn } from '@nuxt/ui'

definePageMeta({ layout: 'seller', middleware: 'auth' })
useHead({ title: 'Katalog Produk — UMKM.ID' })

const { fetchProducts, archiveProduct } = useSeller()
const toast = usePEToast()

const products = ref<ProductDto[]>([])
const loading = ref(true)
const q = ref('')
const status = ref('')

const statusItems = [
  { label: 'Semua status', value: '' },
  { label: 'Draf', value: 'draft' },
  { label: 'Aktif', value: 'active' },
  { label: 'Nonaktif', value: 'inactive' },
  { label: 'Arsip', value: 'archived' },
]

async function load() {
  loading.value = true
  const res = await fetchProducts({ q: q.value, status: status.value })
  loading.value = false
  if (!res.ok) {
    if (res.message === 'UNAUTHENTICATED') navigateTo('/login?next=/seller/produk')
    else if (res.message?.includes('belum memiliki toko')) navigateTo('/seller/onboarding')
    else toast.error('Gagal memuat produk', res.message)
    return
  }
  products.value = res.products
}

let searchTimer: ReturnType<typeof setTimeout> | undefined
watch(q, () => {
  clearTimeout(searchTimer)
  searchTimer = setTimeout(load, 350)
})
watch(status, load)
onMounted(load)

const columns: TableColumn<ProductDto>[] = [
  { id: 'nama', accessorKey: 'name', header: 'Produk' },
  { id: 'kategori', accessorKey: 'categoryName', header: 'Kategori' },
  { id: 'harga', accessorKey: 'price', header: 'Harga' },
  { id: 'stok', accessorKey: 'stock', header: 'Stok' },
  { id: 'status', accessorKey: 'status', header: 'Status' },
  { id: 'aksi', accessorKey: 'id', header: '' },
]

const archiveTarget = ref<ProductDto | null>(null)
const archiveOpen = ref(false)
const archiving = ref(false)

function askArchive(product: ProductDto) {
  archiveTarget.value = product
  archiveOpen.value = true
}

async function onArchive() {
  if (!archiveTarget.value) return
  archiving.value = true
  const res = await archiveProduct(archiveTarget.value.id)
  archiving.value = false
  if (res.ok) {
    toast.success('Produk diarsipkan', `${archiveTarget.value.name} tidak lagi tampil di katalog.`)
    archiveOpen.value = false
    archiveTarget.value = null
    await load()
  }
  else {
    toast.error('Gagal mengarsipkan produk', res.message)
  }
}
</script>

<template>
  <div class="space-y-5">
    <div class="flex flex-wrap items-center justify-between gap-3">
      <div>
        <AppBreadcrumb :items="[{ label: 'Beranda', icon: 'i-lucide-home', to: '/seller' }, { label: 'Katalog Produk' }]" />
        <h1 class="mt-1 text-2xl font-bold tracking-tight text-neutral-900">
          Katalog Produk
        </h1>
        <p class="text-sm text-neutral-600">
          Kelola produk jualan toko Anda — {{ products.length }} produk.
        </p>
      </div>
      <PEButton
        label="Tambah Produk"
        icon="i-lucide-plus"
        to="/seller/produk/baru"
      />
    </div>

    <!-- Filter pencarian + status -->
    <div class="flex flex-wrap items-center gap-3 rounded-xl border border-neutral-200 bg-white p-3">
      <PEInput
        v-model="q"
        icon="i-lucide-search"
        placeholder="Cari nama produk…"
        class="w-full sm:w-72"
      />
      <PESelect
        v-model="status"
        :items="statusItems"
        class="w-full sm:w-48"
      />
    </div>

    <!-- Tabel katalog -->
    <div class="rounded-xl border border-neutral-200 bg-white p-4">
      <PETable
        :data="products"
        :columns="columns"
        :loading="loading"
        empty-text="Belum ada produk — tambahkan produk pertama Anda"
      >
        <template #nama-cell="{ row }">
          <div class="min-w-48">
            <p class="font-semibold text-neutral-900">
              {{ row.original.name }}
            </p>
            <p class="text-xs text-neutral-500">
              {{ row.original.slug }}
            </p>
          </div>
        </template>
        <template #harga-cell="{ row }">
          <span class="font-semibold text-neutral-900">{{ formatRupiah(row.original.price) }}</span>
        </template>
        <template #stok-cell="{ row }">
          <span :class="row.original.stock === 0 ? 'font-semibold text-error-600' : 'text-neutral-700'">{{ row.original.stock }}</span>
        </template>
        <template #status-cell="{ row }">
          <PEStatus
            :value="row.original.status"
            entity="products"
            size="xs"
          />
        </template>
        <template #aksi-cell="{ row }">
          <div class="flex justify-end gap-1">
            <PEButton
              label="Edit"
              variant="ghost"
              size="xs"
              icon="i-lucide-pencil"
              :to="`/seller/produk/${row.original.id}`"
            />
            <PEButton
              label="Arsip"
              variant="ghost"
              size="xs"
              icon="i-lucide-archive"
              color="error"
              @click="askArchive(row.original)"
            />
          </div>
        </template>
      </PETable>

      <!-- Empty state dengan CTA -->
      <div
        v-if="!loading && products.length === 0"
        class="flex flex-col items-center gap-3 py-10 text-center"
      >
        <span class="flex h-14 w-14 items-center justify-center rounded-full bg-brand-50 text-2xl text-brand-600 i-lucide-package-open" />
        <p class="text-sm font-semibold text-neutral-900">
          Katalog masih kosong
        </p>
        <p class="max-w-sm text-xs text-neutral-600">
          Tambahkan produk pertama agar pembeli bisa menemukan toko Anda di marketplace.
        </p>
        <PEButton
          label="Tambah Produk Pertama"
          icon="i-lucide-plus"
          to="/seller/produk/baru"
          size="sm"
        />
      </div>
    </div>

    <PEModal
      v-model:open="archiveOpen"
      title="Arsipkan produk ini?"
      :description="`Produk ${archiveTarget?.name ?? ''} disembunyikan dari katalog — riwayat pesanan tetap tersimpan.`"
      confirm-label="Arsipkan"
      confirm-color="error"
      :loading="archiving"
      @confirm="onArchive"
    />
  </div>
</template>
