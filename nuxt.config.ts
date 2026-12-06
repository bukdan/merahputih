export default defineNuxtConfig({

  /**
   * Runtime config Supabase UMKM.ID (kunci API format baru):
   * - public: URL + publishable key (sb_publishable_*) — aman sampai ke client
   *   karena RLS yang mengunci.
   * - privat (supabaseSecretKey): sb_secret_* HANYA di server/API route;
   *   tidak pernah masuk client bundle.
   */

  modules: [
    '@nuxt/ui',
    '@nuxt/fonts',
    '@nuxt/eslint',
  ],

  components: [
    { path: '~/components/ui', pathPrefix: false },
    { path: '~/components/layout', pathPrefix: false },
    { path: '~/components', pathPrefix: false },
  ],

  devtools: {
    enabled: true,
  },

  app: {
    head: {
      titleTemplate: 'UMKM.ID — Marketplace UMKM Indonesia',
      htmlAttrs: {
        lang: 'id',
      },
      meta: [
        {
          name: 'description',
          content:
            'Platform marketplace untuk UMKM Indonesia: buka toko, kelola pesanan, dan atur ongkir dengan wallet ongkir otomatis.',
        },
      ],
    },
  },

  css: [
    '~/assets/css/main.css',
  ],
  runtimeConfig: {
    public: {
      supabaseUrl: process.env.SUPABASE_URL,
      supabaseKey: process.env.SUPABASE_PUBLISHABLE_KEY,
    },
    supabaseSecretKey: process.env.SUPABASE_SECRET_KEY,
  },
  compatibilityDate: '2026-11-14',

  /**
   * Preview workspace mem-proxies domain eksternal ke port 3000 dan Host
   * header-nya berubah tiap sesi — untuk fase dev sandbox kita izinkan semua
   * host. Produksi tidak terpengaruh (server produksi bukan Vite dev).
   */
  vite: {
    server: {
      allowedHosts: true,
    },
  },

  typescript: {
    strict: true,
  },

  eslint: {
    config: {
      stylistic: {
        indent: 2,
        quotes: 'single',
        semi: false,
      },
    },
  },

  /**
   * Font utama: Plus Jakarta Sans dari paket fontsource — tidak bergantung
   * akses jaringan ke Google Fonts.
   */
  fonts: {
    providers: {
      google: false,
      bunny: false,
      fontshare: false,
      adobe: false,
    },
  },
})
