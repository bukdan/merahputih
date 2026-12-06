<script setup lang="ts">
/**
 * Halaman Login — email+password atau Google.
 * Berhasil → /seller (dashboard mengarahkan ke onboarding bila belum buat toko).
 */
import { loginSchema } from '#shared/schemas/onboarding.schema'

definePageMeta({ layout: 'default' })
useHead({ title: 'Masuk — UMKM.ID' })

const route = useRoute()
const { signInEmail, signInWithGoogle, ensureReady } = useAuth()
const toast = usePEToast()

const state = reactive({ email: '', password: '' })
const loading = ref(false)

onMounted(async () => {
  const current = await ensureReady()
  if (current) navigateTo((route.query.next as string) || '/seller')
})

async function onSubmit() {
  loading.value = true
  const res = await signInEmail(state.email, state.password)
  loading.value = false
  if (res.error) {
    toast.error('Gagal masuk', res.error)
    return
  }
  navigateTo((route.query.next as string) || '/seller')
}

async function onSubmitGoogle() {
  loading.value = true
  const res = await signInWithGoogle()
  loading.value = false
  if (!res.ok) toast.warning('Google belum siap', res.message)
}
</script>

<template>
  <div class="mx-auto max-w-md space-y-6">
    <div class="text-center space-y-1">
      <h1 class="text-2xl font-bold tracking-tight text-neutral-900">
        Masuk ke UMKM.ID
      </h1>
      <p class="text-sm text-neutral-600">
        Kelola toko, pesanan, dan wallet ongkir Anda.
      </p>
    </div>

    <PECard>
      <div class="space-y-5">
        <PEButton
          label="Masuk dengan Google"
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
          :schema="loginSchema"
          :state="state"
          hide-actions
          @submit="onSubmit"
        >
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
            v-model="state.password"
            label="Password"
            name="password"
            type="password"
            icon="i-lucide-lock"
            placeholder="Password Anda"
            required
          />
          <PEButton
            label="Masuk"
            type="submit"
            block
            size="lg"
            :loading="loading"
          />
        </PEForm>
      </div>
    </PECard>

    <p class="text-center text-sm text-neutral-600">
      Belum punya akun?
      <NuxtLink
        to="/register"
        class="font-semibold text-brand-600 hover:text-brand-700"
      >
        Daftar jadi seller
      </NuxtLink>
    </p>
  </div>
</template>
