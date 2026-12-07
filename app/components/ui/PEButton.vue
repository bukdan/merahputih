<script setup lang="ts">
/**
 * PEButton — tombol standar UMKM.ID (Layer 3, sumber: UButton).
 *
 * ATURAN: halaman tidak boleh memakai UButton langsung. Semua tombol
 * mengikuti PEButton agar perubahan gaya cukup di satu komponen.
 *
 * Kontras aksesibilitas: tombol solid primary memakai teks PUTIH di atas
 * merah brand-600 (#dc2626 — kontras AA); outline/soft/ghost primary memakai
 * teks brand-700 (#b91c1c, kontras AA di putih), bukan brand-500 merah murni.
 */
type Props = {
  label: string
  variant?: 'solid' | 'outline' | 'soft' | 'ghost'
  color?: 'primary' | 'neutral' | 'success' | 'error'
  size?: 'xs' | 'sm' | 'md' | 'lg'
  icon?: string
  trailingIcon?: string
  block?: boolean
  /** Jika diisi, tombol dirender sebagai tautan navigasi (NuxtLink). */
  to?: string
  type?: 'button' | 'submit' | 'reset'
  loading?: boolean
  disabled?: boolean
}

const props = withDefaults(defineProps<Props>(), {
  variant: 'solid',
  color: 'primary',
  size: 'md',
  icon: undefined,
  trailingIcon: undefined,
  block: false,
  to: undefined,
  type: 'button',
  loading: false,
  disabled: false,
})

const emit = defineEmits<{
  click: []
}>()

/**
 * Radius 8 px (standar compact) + kontras aksesibilitas:
 * - solid primary: teks putih di atas merah brand-600 (#dc2626, kontras AA);
 * - outline/soft/ghost primary: teks brand-700 (#b91c1c, kontras AA di putih),
 *   bukan brand-500 merah murni.
 */
const baseClasses = computed(() => {
  const classes = ['rounded-lg']
  if (props.color === 'primary') {
    classes.push(props.variant === 'solid' ? 'text-white' : 'text-brand-700')
  }
  return classes.join(' ')
})
</script>

<template>
  <UButton
    :label="label"
    :variant="variant"
    :color="color"
    :size="size"
    :icon="icon"
    :trailing-icon="trailingIcon"
    :block="block"
    :to="to"
    :type="type"
    :loading="loading"
    :disabled="disabled"
    :class="baseClasses"
    @click="emit('click')"
  />
</template>
