<script setup lang="ts">
/**
 * Tambah Produk (F4) — form satu halaman; server membuat produk bersama
 * varian "Standar" (tempat harga & stok hidup). Status: draf atau aktif.
 */
import { productCreateSchema } from '#shared/schemas/product.schema'
import type { ProductCreateInput } from '#shared/schemas/product.schema'

definePageMeta({ layout: 'seller', middleware: 'auth' })
useHead({ title: 'Tambah Produk — UMKM.ID' })

const { reference, fetchReference, createProduct } = useSeller()
const toast = usePEToast()

const loading = ref(false)
const state = reactive({
  name: '',
  category_id: '',
  description: '',
  sku: '',
  condition: 'new',
  weight_gram: '',
  price: '',
  compare_at_price: '',
  stock_quantity: '',
  status: 'draft',
})

onMounted(async () => {
  await fetchReference()
})

const categoryItems = computed(() =>
  (reference.value?.categories ?? []).map(c => ({ label: c.name, value: c.id })))

const conditionItems = [
  { label: 'Baru', value: 'new' },
  { label: 'Bekas', value: 'used' },
]

const statusItems = [
  { label: 'Draf — belum tampil di marketplace', value: 'draft' },
  { label: 'Aktif — langsung tayang', value: 'active' },
]

async function onSubmit() {
  loading.value = true
  const res = await createProduct({ ...state } as unknown as ProductCreateInput)
  loading.value = false
  if (!res.ok) {
    if (res.message === 'UNAUTHENTICATED') navigateTo('/login?next=/seller/produk/baru')
    else toast.error('Gagal membuat produk', res.message)
    return
  }
  toast.success('Produk dibuat', `${state.name} masuk katalog toko Anda.`)
  navigateTo('/seller/produk')
}
</script>

<template>
  <div class="mx-auto max-w-3xl space-y-5">
    <div class="space-y-1">
      <AppBreadcrumb :items="[{ label: 'Beranda', icon: 'i-lucide-home', to: '/seller' }, { label: 'Katalog Produk', to: '/seller/produk' }, { label: 'Tambah Produk' }]" />
      <h1 class="text-2xl font-bold tracking-tight text-neutral-900">
        Tambah Produk
      </h1>
      <p class="text-sm text-neutral-600">
        Isi detail produk — harga dan stok tersimpan pada varian standar dan bisa dipecah varian lain nanti.
      </p>
    </div>

    <PEForm
      :schema="productCreateSchema"
      :state="state"
      submit-label="Simpan Produk"
      :loading="loading"
      @submit="onSubmit"
    >
      <PECard
        title="Informasi Produk"
        description="Nama dan kategori membantu pembeli menemukan produk Anda."
      >
        <div class="space-y-4">
          <PEInput
            v-model="state.name"
            label="Nama produk"
            name="name"
            icon="i-lucide-package"
            placeholder="Contoh: Keripik Singkong Balado 250g"
            required
          />
          <PESelect
            v-model="state.category_id"
            label="Kategori"
            name="category_id"
            :items="categoryItems"
            icon="i-lucide-list"
            placeholder="Pilih kategori produk"
          />
          <PEInput
            v-model="state.description"
            label="Deskripsi (opsional)"
            name="description"
            type="textarea"
            :rows="4"
            placeholder="Jelaskan isi paket, bahan, cara penyimpanan…"
          />
          <PEInput
            v-model="state.sku"
            label="SKU (opsional)"
            name="sku"
            icon="i-lucide-barcode"
            placeholder="keripik-250g-balado"
            hint="Kode unik produk — kosongkan bila belum ada."
          />
        </div>
      </PECard>

      <PECard
        title="Harga & Stok"
        description="Harga dalam rupiah tanpa titik, contoh: 75000."
      >
        <div class="grid gap-4 sm:grid-cols-2">
          <PEInput
            v-model="state.price"
            label="Harga jual"
            name="price"
            type="number"
            icon="i-lucide-banknote"
            placeholder="75000"
            required
          />
          <PEInput
            v-model="state.compare_at_price"
            label="Harga sebelum diskon (opsional)"
            name="compare_at_price"
            type="number"
            icon="i-lucide-percent"
            placeholder="90000"
          />
          <PEInput
            v-model="state.stock_quantity"
            label="Stok tersedia"
            name="stock_quantity"
            type="number"
            icon="i-lucide-boxes"
            placeholder="50"
          />
          <PEInput
            v-model="state.weight_gram"
            label="Berat (gram)"
            name="weight_gram"
            type="number"
            icon="i-lucide-scale"
            placeholder="250"
            hint="Dipakai perhitungan ongkir nanti."
          />
        </div>
      </PECard>

      <PECard
        title="Publikasi"
        description="Simpan sebagai draf dulu, atau langsung tayang di marketplace."
      >
        <div class="grid gap-4 sm:grid-cols-2">
          <PESelect
            v-model="state.condition"
            label="Kondisi produk"
            name="condition"
            :items="conditionItems"
            icon="i-lucide-sparkles"
          />
          <PESelect
            v-model="state.status"
            label="Status"
            name="status"
            :items="statusItems"
            icon="i-lucide-eye"
          />
        </div>
      </PECard>
    </PEForm>
  </div>
</template>
