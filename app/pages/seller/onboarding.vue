<script setup lang="ts">
/**
 * Onboarding Toko — form 3 bagian (identitas, lokasi, tema) yang menyimpan
 * SATU baris stores + settings + wallet + tema via POST /api/seller/store.
 * Slug disarankan otomatis dari nama toko dan tetap bisa diedit.
 */
import { storeCreateSchema } from '#shared/schemas/onboarding.schema'
import type { ThemeDto } from '#shared/types/umkm'

definePageMeta({ layout: 'seller', middleware: 'auth' })
useHead({ title: 'Onboarding Toko — UMKM.ID' })

const { reference, fetchReference, createStore } = useSeller()
const toast = usePEToast()

const loading = ref(false)
const slugTouched = ref(false)

const state = reactive({
  store_name: '',
  slug: '',
  description: '',
  province_id: '',
  city_id: '',
  address_detail: '',
  phone: '',
  theme_slug: 'umkm-classic',
})

onMounted(async () => {
  await fetchReference()
  state.province_id = [...new Set(reference.value?.cities.map(c => c.provinceId))][0] ?? ''
})

watch(() => state.store_name, (name) => {
  if (!slugTouched.value) {
    state.slug = name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 50)
  }
})

const provinceItems = computed(() =>
  [...new Map((reference.value?.cities ?? []).map(c => [c.provinceId, c.provinceName])).entries()]
    .map(([id, name]) => ({ label: name, value: id }))
    .sort((a, b) => a.label.localeCompare(b.label)))

const cityItems = computed(() =>
  (reference.value?.cities ?? [])
    .filter(c => c.provinceId === state.province_id)
    .map(c => ({ label: `${c.name}`, value: c.id })))

watch(() => state.province_id, () => { state.city_id = '' })

const slugReserved = computed(() => reference.value?.reservedSlugs.includes(state.slug) ?? false)

const themeList = computed<ThemeDto[]>(() => reference.value?.themes ?? [])

async function onSubmit() {
  loading.value = true
  const res = await createStore({
    store_name: state.store_name,
    slug: state.slug,
    description: state.description,
    province_id: state.province_id,
    city_id: state.city_id,
    address_detail: state.address_detail,
    phone: state.phone,
    theme_slug: state.theme_slug as 'umkm-classic' | 'umkm-modern' | 'umkm-minimal' | 'umkm-bold',
  })
  loading.value = false
  if (!res.ok) {
    if (res.message === 'UNAUTHENTICATED') navigateTo('/login?next=/seller/onboarding')
    else toast.error('Gagal membuat toko', res.message)
    return
  }
  toast.success('Toko berhasil dibuat', `Selamat datang di dashboard, ${res.store?.storeName}!`)
  navigateTo('/seller')
}
</script>

<template>
  <div class="mx-auto max-w-3xl space-y-5">
    <div class="space-y-1">
      <AppBreadcrumb :items="[{ label: 'Beranda', icon: 'i-lucide-home', to: '/seller' }, { label: 'Onboarding Toko' }]" />
      <h1 class="text-2xl font-bold tracking-tight text-neutral-900">
        Buat Toko Anda
      </h1>
      <p class="text-sm text-neutral-600">
        Tiga langkah singkat — setelah ini Anda masuk ke dashboard penjual dengan toko siap dikembangkan.
      </p>
    </div>

    <PEForm
      :schema="storeCreateSchema"
      :state="state"
      hide-actions
      @submit="onSubmit"
    >
      <PECard
        title="1. Identitas Toko"
        description="Nama dan slug tampil di alamat toko Anda nanti: umkm.id/toko/slug"
      >
        <div class="space-y-4">
          <PEInput
            v-model="state.store_name"
            label="Nama toko"
            name="store_name"
            icon="i-lucide-store"
            placeholder="Contoh: Batik Larasati"
            required
          />
          <PEInput
            v-model="state.slug"
            label="Slug toko"
            name="slug"
            icon="i-lucide-link"
            placeholder="batik-larasati"
            hint="Huruf kecil, angka, dan tanda hubung. Dinamis dari nama toko — boleh diedit."
            :error-message="slugReserved ? 'Slug ini reserved oleh sistem — pilih lain' : undefined"
            required
          />
          <PEInput
            v-model="state.description"
            label="Deskripsi singkat (opsional)"
            name="description"
            type="textarea"
            :rows="3"
            placeholder="Ceritakan produk unggulan toko Anda…"
          />
        </div>
      </PECard>

      <PECard
        title="2. Lokasi Toko"
        description="Dipakai untuk perhitungan ongkir dan alamat pengiriman default."
        class="mt-4"
      >
        <div class="grid gap-4 sm:grid-cols-2">
          <PESelect
            v-model="state.province_id"
            label="Provinsi"
            name="province_id"
            icon="i-lucide-map-pin"
            :items="provinceItems"
            required
          />
          <PESelect
            v-model="state.city_id"
            label="Kota / Kabupaten"
            name="city_id"
            icon="i-lucide-building-2"
            :items="cityItems"
            :disabled="!state.province_id"
            required
          />
        </div>
        <div class="mt-4 grid gap-4 sm:grid-cols-2">
          <PEInput
            v-model="state.address_detail"
            label="Alamat lengkap"
            name="address_detail"
            placeholder="Jalan, nomor, RT/RW…"
            required
          />
          <PEInput
            v-model="state.phone"
            label="Nomor HP toko"
            name="phone"
            type="tel"
            icon="i-lucide-phone"
            placeholder="081234567890"
            required
          />
        </div>
      </PECard>

      <PECard
        title="3. Pilih Tema Toko"
        description="Tema menentukan warna dan gaya halaman toko Anda — bisa diganti kapan saja."
        class="mt-4"
      >
        <div class="grid gap-3 sm:grid-cols-2">
          <button
            v-for="t in themeList"
            :key="t.slug"
            type="button"
            class="flex flex-col gap-2 rounded-xl border-2 p-4 text-left transition-colors"
            :class="state.theme_slug === t.slug ? 'border-brand-600 bg-brand-50' : 'border-neutral-200 bg-white hover:border-neutral-300'"
            @click="state.theme_slug = t.slug"
          >
            <span class="flex items-center gap-2">
              <span
                class="h-6 w-6 rounded-full"
                :style="{ backgroundColor: (t.configuration.primary as string) || '#dc2626' }"
              />
              <span
                class="h-6 w-6 rounded-full"
                :style="{ backgroundColor: (t.configuration.accent as string) || '#171717' }"
              />
              <span class="text-sm font-bold text-neutral-900">{{ t.name }}</span>
            </span>
            <span class="text-xs leading-relaxed text-neutral-600">{{ t.description }}</span>
          </button>
        </div>
        <input
          type="hidden"
          name="theme_slug"
          :value="state.theme_slug"
        >
      </PECard>

      <div class="mt-5 flex items-center justify-end gap-3">
        <PEButton
          label="Buat Toko & Masuk Dashboard"
          type="submit"
          size="lg"
          :loading="loading"
        />
      </div>
    </PEForm>
  </div>
</template>
