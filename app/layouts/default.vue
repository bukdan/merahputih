<template>
  <div class="min-h-screen bg-neutral-50">
    <header class="border-b border-neutral-200 bg-white">
      <div class="mx-auto flex h-14 w-full max-w-6xl items-center justify-between px-4 sm:px-6">
        <NuxtLink
          to="/"
          class="flex items-center gap-2"
        >
          <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-brand-600 text-sm font-bold text-white">U</span>
          <span class="text-base font-bold tracking-tight text-neutral-900">UMKM.ID</span>
        </NuxtLink>
        <nav class="flex items-center gap-2">
          <PEButton
            label="Masuk"
            variant="ghost"
            color="neutral"
            to="/login"
          />
          <PEButton
            label="Daftar Jadi Seller"
            to="/register"
          />
        </nav>
      </div>
    </header>
    <main class="mx-auto w-full max-w-6xl px-4 pb-16 pt-8 sm:px-6">
      <slot />
    </main>
  </div>
</template>
