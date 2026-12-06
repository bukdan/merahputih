<script setup lang="ts">
/**
 * Beranda UMKM.ID — nilai + pintu alur seller:
 * daftar (Google/email) → onboarding toko → dashboard penjual.
 */
useHead({ title: 'UMKM.ID — Marketplace UMKM Indonesia' })

const FEATURES = [
  { icon: 'i-lucide-store', title: 'Toko Online Langsung', desc: 'Buka toko dengan slug sendiri, pilih 1 dari 4 tema siap pakai, dan mulai tampil di marketplace dalam hitungan menit.' },
  { icon: 'i-lucide-wallet', title: 'Wallet Ongkir Otomatis', desc: 'Saldo pengiriman khusus: top up sekali, setiap order otomatis ditahan dan dibayarkan ke kurir tanpa keluar dari dashboard.' },
  { icon: 'i-lucide-package', title: 'Katalog & Stok Rapi', desc: 'Kelola produk, variasi, dan stok dengan riwayat pergerakan inventori yang tercatat di server.' },
]

const STEPS = [
  { n: 1, title: 'Daftar', desc: 'Masuk dengan Google atau email — profil dan peran otomatis dibuat di Supabase.' },
  { n: 2, title: 'Onboarding Toko', desc: 'Isi nama toko, slug, lokasi, dan pilih tema — toko langsung tersimpan di database.' },
  { n: 3, title: 'Dashboard', desc: 'Pantau pesanan, saldo wallet, dan langkah berikutnya dari satu beranda seller.' },
  { n: 4, title: 'Tumbuh', desc: 'Boost produk, voucher, dan langganan menyusul di fase pengembangan berikutnya.' },
]
</script>

<template>
  <div class="space-y-12">
    <section class="grid items-center gap-8 rounded-2xl border border-neutral-200 bg-white p-8 md:grid-cols-2 md:p-12">
      <div class="space-y-5">
        <PEStatus
          value="active"
          entity="stores"
          label="Supabase live — 82 tabel terpasang"
        />
        <h1 class="text-3xl font-bold tracking-tight text-neutral-900 sm:text-4xl">
          Jualan Lebih Gampang untuk
          <span class="text-brand-600">UMKM Indonesia</span>
        </h1>
        <p class="text-base leading-relaxed text-neutral-600">
          Satu platform untuk membuka toko, mengelola pesanan, dan mengatur ongkir dengan wallet.
          Dibangun di atas Nuxt 4 + Supabase dengan pola arsitektur yang sudah teruji: satu pintu
          data di server, kontrak tipe dari database, dan keamanan berlapis RLS.
        </p>
        <div class="flex flex-wrap gap-3">
          <PEButton
            label="Mulai Jualan — Daftar Sekarang"
            to="/register"
            size="lg"
          />
          <PEButton
            label="Sudah punya akun? Masuk"
            variant="outline"
            size="lg"
            to="/login"
          />
        </div>
      </div>
      <div class="grid gap-3 rounded-xl bg-neutral-900 p-6 text-neutral-100">
        <p class="text-xs font-semibold uppercase tracking-wider text-neutral-400">
          Alur seller
        </p>
        <div
          v-for="step in STEPS"
          :key="step.n"
          class="flex gap-3 rounded-lg bg-neutral-800/60 p-3"
        >
          <span class="flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-brand-600 text-sm font-bold text-white">{{ step.n }}</span>
          <div>
            <p class="text-sm font-semibold">
              {{ step.title }}
            </p>
            <p class="text-xs text-neutral-400">
              {{ step.desc }}
            </p>
          </div>
        </div>
      </div>
    </section>

    <section class="space-y-4">
      <h2 class="text-xl font-bold text-neutral-900">
        Kenapa jualan di sini
      </h2>
      <div class="grid gap-4 md:grid-cols-3">
        <PECard
          v-for="f in FEATURES"
          :key="f.title"
        >
          <div class="space-y-2">
            <span class="flex h-10 w-10 items-center justify-center rounded-lg bg-brand-50 text-xl text-brand-600" :class="f.icon" />
            <h3 class="text-base font-bold text-neutral-900">
              {{ f.title }}
            </h3>
            <p class="text-sm leading-relaxed text-neutral-600">
              {{ f.desc }}
            </p>
          </div>
        </PECard>
      </div>
    </section>
  </div>
</template>
