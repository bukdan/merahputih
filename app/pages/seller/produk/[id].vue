<script setup lang="ts">
/**
 * Edit Produk (F4) — muat detail produk, ubah field, arsipkan lewat
 * PEModal konfirmasi. Update menyentuh produk + varian "Standar" sekaligus.
 */
import { productUpdateSchema } from '#shared/schemas/product.schema'
import type { ProductUpdateInput } from '#shared/schemas/product.schema'

definePageMeta({ layout: 'seller', middleware: 'auth' })
useHead({ title: 'Edit Produk — UMKM.ID' })

const route = useRoute()
const { reference, fetchReference, fetchProduct, updateProduct, archiveProduct } = useSeller()
const toast = usePEToast()

const productId = route.params.id as string
const productName = ref('')

const loading = ref(true)
const saving = ref(false)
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
  const res = await fetchProduct(productId)
  if (!res.ok || !res.product) {
    toast.error('Produk tidak ditemukan', res.message)
    navigateTo('/seller/produk')
    return
  }
  const p = res.product
  productName.value = p.name
  Object.assign(state, {
    name: p.name,
    category_id: p.categoryId ?? '',
    description: p.description ?? '',
    sku: p.sku ?? '',
    condition: p.condition,
    weight_gram: String(p.weightGram),
    price: p.price ? String(p.price) : '',
    compare_at_price: p.compareAtPrice ? String(p.compareAtPrice) : '',
    stock_quantity: String(p.stock),
    status: p.status === 'archived' ? 'inactive' : p.status,
  })
  loading.value = false
})

async function onSubmit() {
  saving.value = true
  const res = await updateProduct(productId, { ...state } as unknown as ProductUpdateInput)
  saving.value = false
  if (!res.ok) {
    if (res.message === 'UNAUTHENTICATED') navigateTo('/login?next=/seller/produk')
    else toast.error('Gagal menyimpan perubahan', res.message)
    return
  }
  toast.success('Perubahan tersimpan', `${state.name} berhasil diperbarui.`)
  navigateTo('/seller/produk')
}

const archiveOpen = ref(false)
const archiving = ref(false)

async function onArchive() {
  archiving.value = true
  const res = await archiveProduct(productId)
  archiving.value = false
  if (res.ok) {
    toast.success('Produk diarsipkan', `${productName.value} disembunyikan dari katalog.`)
    navigateTo('/seller/produk')
  }
  else {
    toast.error('Gagal mengarsipkan produk', res.message)
  }
}
</script>

<template>
  <div class="mx-auto max-w-3xl space-y-5">
    <div class="space-y-1">
      <AppBreadcrumb :items="[{ label: 'Beranda', icon: 'i-lucide-home', to: '/seller' }, { label: 'Katalog Produk', to: '/seller/produk' }, { label: 'Edit Produk' }]" />
      <h1 class="text-2xl font-bold tracking-tight text-neutral-900">
        {{ loading ? 'Memuat…' : productName }}
      </h1>
      <p class="text-sm text-neutral-600">
        Ubah detail produk, harga, stok, atau status publikasi — semua tersimpan sekali klik.
      </p>
    </div>

    <div
      v-if="loading"
      class="space-y-3"
    >
      <div
        v-for="i in 3"
        :key="i"
        class="h-40 animate-pulse rounded-xl bg-neutral-200"
      />
    </div>

    <PEForm
      v-else
      :schema="productUpdateSchema"
      :state="state"
      submit-label="Simpan Perubahan"
      :loading="saving"
      @submit="onSubmit"
    >
      <PECard
        title="Informasi Produk"
        description="Nama produk juga memperbarui slug katalog otomatis."
      >
        <div class="space-y-4">
          <PEInput
            v-model="state.name"
            label="Nama produk"
            name="name"
            icon="i-lucide-package"
            required
          />
          <PESelect
            v-model="state.category_id"
            label="Kategori"
            name="category_id"
            :items="(reference?.categories ?? []).map(c => ({ label: c.name, value: c.id }))"
            icon="i-lucide-list"
          />
          <PEInput
            v-model="state.description"
            label="Deskripsi"
            name="description"
            type="textarea"
            :rows="4"
          />
          <PEInput
            v-model="state.sku"
            label="SKU"
            name="sku"
            icon="i-lucide-barcode"
            hint="Kosongkan bila tanpa SKU."
          />
        </div>
      </PECard>

      <PECard
        title="Harga & Stok"
        description="Perubahan langsung berlaku di katalog pembeli."
      >
        <div class="grid gap-4 sm:grid-cols-2">
          <PEInput
            v-model="state.price"
            label="Harga jual"
            name="price"
            type="number"
            icon="i-lucide-banknote"
            required
          />
          <PEInput
            v-model="state.compare_at_price"
            label="Harga sebelum diskon"
            name="compare_at_price"
            type="number"
            icon="i-lucide-percent"
            hint="0 atau kosong = tanpa diskon."
          />
          <PEInput
            v-model="state.stock_quantity"
            label="Stok tersedia"
            name="stock_quantity"
            type="number"
            icon="i-lucide-boxes"
          />
          <PEInput
            v-model="state.weight_gram"
            label="Berat (gram)"
            name="weight_gram"
            type="number"
            icon="i-lucide-scale"
          />
        </div>
      </PECard>

      <PECard
        title="Status"
        description="Nonaktif menyembunyikan produk tanpa menghapusnya."
      >
        <PESelect
          v-model="state.status"
          label="Status produk"
          name="status"
          :items="[
            { label: 'Draf — belum tampil', value: 'draft' },
            { label: 'Aktif — tayang di marketplace', value: 'active' },
            { label: 'Nonaktif — sementara disembunyikan', value: 'inactive' },
          ]"
          icon="i-lucide-eye"
        />
      </PECard>
    </PEForm>

    <PEModal
      v-model:open="archiveOpen"
      title="Arsipkan produk ini?"
      :description="`Produk ${productName} disembunyikan dari katalog — riwayat pesanan tetap tersimpan.`"
      confirm-label="Arsipkan"
      confirm-color="error"
      :loading="archiving"
      @confirm="onArchive"
    />
  </div>
</template>
