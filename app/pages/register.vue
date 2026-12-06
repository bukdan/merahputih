<script setup lang="ts">
/**
 * Halaman Register — daftar akun seller.
 * Jalur 1: Google (OAuth Supabase, satu klik; profil dibuat trigger DB).
 * Jalur 2: email + password (PEForm + registerSchema zod).
 * Setelah sesi ada → /seller/onboarding.
 */
import { registerSchema } from '#shared/schemas/onboarding.schema'

definePageMeta({ layout: 'default' })
useHead({ title: 'Daftar Seller — UMKM.ID' })

const { signInWithGoogle, signUpEmail, ensureReady } = useAuth()
const toast = usePEToast()

const state = reactive({
  full_name: '',
  email: '',
  phone: '',
  password: '',
})

const loading = ref(false)
const submitted = ref(false)

// Sudah login → langsung onboarding (mis. kembali ke halaman ini dari sesi lama).
onMounted(async () => {
  const current = await ensureReady()
  if (current) navigateTo('/seller/onboarding')
})

async function onSubmitGoogle() {
  loading.value = true
  const res = await signInWithGoogle()
  loading.value = false
  if (!res.ok) toast.warning('Google belum siap', res.message)
}

async function onSubmit() {
  loading.value = true
  const res = await signUpEmail({
    full_name: state.full_name,
    email: state.email,
    phone: state.phone,
    password: state.password,
  })
  loading.value = false
  if (res.error) {
    toast.error('Pendaftaran gagal', res.error)
    return
  }
  if (res.session) {
    navigateTo('/seller/onboarding')
    return
  }
  // Email konfirmasi diaktifkan di proyek Supabase → tampilkan panduan.
  submitted.value = true
  toast.info('Cek email Anda', 'Kami mengirim tautan konfirmasi — buka lalu lanjut ke onboarding.')
}
</script>

<template>
  <div class="mx-auto max-w-md space-y-6">
    <div class="text-center space-y-1">
      <h1 class="text-2xl font-bold tracking-tight text-neutral-900">
        Buka Toko di UMKM.ID
      </h1>
      <p class="text-sm text-neutral-600">
        Gratis — satu menit untuk onboarding, langsung ke dashboard penjual.
      </p>
    </div>

    <PECard>
      <div
        v-if="submitted"
        class="space-y-3 text-center py-4"
      >
        <span class="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-info-50 text-2xl text-info-600 i-lucide-mail-check" />
        <h2 class="text-base font-bold text-neutral-900">
          Konfirmasi email Anda
        </h2>
        <p class="text-sm text-neutral-600">
          Kami mengirim tautan ke <b>{{ state.email }}</b>. Klik tautan itu untuk mengaktifkan akun,
          lalu Anda otomatis diarahkan ke onboarding toko.
        </p>
      </div>

      <div
        v-else
        class="space-y-5"
      >
        <PEButton
          label="Daftar dengan Google"
          icon="i-lucide-chrome"
          variant="outline"
          block
          size="lg"
          :loading="loading"
          @click="onSubmitGoogle"
        />

        <div class="flex items-center gap-3 text-xs text-neutral-400">
          <span class="h-px flex-1 bg-neutral-200" />
          atau dengan email
          <span class="h-px flex-1 bg-neutral-200" />
        </div>

        <PEForm
          :schema="registerSchema"
          :state="state"
          hide-actions
          @submit="onSubmit"
        >
          <PEInput
            v-model="state.full_name"
            label="Nama lengkap"
            name="full_name"
            icon="i-lucide-user"
            placeholder="Nama Anda"
            required
          />
          <PEInput
            v-model="state.email"
            label="Email"
            name="email"
            type="email"
            icon="i-lucide-mail"
            placeholder="nama@email.com"
            required
          />
          <PEInput
            v-model="state.phone"
            label="Nomor HP (WhatsApp)"
            name="phone"
            type="tel"
            icon="i-lucide-phone"
            placeholder="081234567890"
            required
          />
          <PEInput
            v-model="state.password"
            label="Password"
            name="password"
            type="password"
            icon="i-lucide-lock"
            placeholder="Minimal 8 karakter"
            required
          />
          <PEButton
            label="Buat Akun Seller"
            type="submit"
            block
            size="lg"
            :loading="loading"
          />
        </PEForm>
      </div>
    </PECard>

    <p class="text-center text-sm text-neutral-600">
      Sudah punya akun?
      <NuxtLink
        to="/login"
        class="font-semibold text-brand-600 hover:text-brand-700"
      >
        Masuk di sini
      </NuxtLink>
    </p>
  </div>
</template>
