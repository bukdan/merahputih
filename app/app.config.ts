/**
 * Konfigurasi Nuxt UI v4 untuk UMKM.ID.
 *
 * - primary = brand (merah #dc2626); neutral = stone hangat.
 * - Default komponen ditegakkan global (button md/primary, kartu kompak
 *   dengan border halus) agar tampilan seragam antar halaman seller.
 */
export default defineAppConfig({
  ui: {
    colors: {
      primary: 'brand',
      secondary: 'neutral',
      success: 'success',
      warning: 'warning',
      error: 'error',
      info: 'info',
      neutral: 'stone',
    },

    button: {
      defaultVariants: {
        size: 'md',
        color: 'primary',
      },
    },

    card: {
      slots: {
        root: 'rounded-xl border border-default shadow-[0_4px_20px_rgba(0,0,0,0.05)]',
        header: 'px-4! py-3!',
        body: 'p-4!',
        footer: 'px-4! py-3!',
      },
    },

    modal: {
      slots: {
        header: 'px-4! py-3! min-h-0!',
        body: 'p-4!',
        footer: 'px-4! py-3!',
      },
    },
  },
})
