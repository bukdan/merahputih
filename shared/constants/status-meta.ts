/**
 * Status meta UMKM.ID — label Indonesia + tone visual per entity.
 * API identik dengan pola PEKERJA EVENT (status-meta.ts): satu konstanta
 * pusat; komponen (PEStatus) dilarang memetakan status sendiri.
 */
import type { PEStatusTone } from '#shared/types/ui'

export type StatusMeta = { label: string, tone: PEStatusTone }

export type PEStatusEntity
  = | 'orders'
    | 'stores'
    | 'products'
    | 'payments'
    | 'shipments'
    | 'kyc'

const ORDERS: Record<string, StatusMeta> = {
  pending_payment: { label: 'Menunggu Pembayaran', tone: 'warning' },
  paid: { label: 'Dibayar', tone: 'info' },
  processing: { label: 'Diproses', tone: 'info' },
  ready_to_ship: { label: 'Siap Kirim', tone: 'info' },
  shipped: { label: 'Dikirim', tone: 'info' },
  delivered: { label: 'Sampai Tujuan', tone: 'success' },
  completed: { label: 'Selesai', tone: 'success' },
  cancelled: { label: 'Dibatalkan', tone: 'error' },
  refunded: { label: 'Dana Kembali', tone: 'neutral' },
}

const STORES: Record<string, StatusMeta> = {
  draft: { label: 'Draf', tone: 'neutral' },
  active: { label: 'Aktif', tone: 'success' },
  suspended: { label: 'Ditangguhkan', tone: 'warning' },
  closed: { label: 'Ditutup', tone: 'error' },
}

const PRODUCTS: Record<string, StatusMeta> = {
  draft: { label: 'Draf', tone: 'neutral' },
  active: { label: 'Aktif', tone: 'success' },
  inactive: { label: 'Nonaktif', tone: 'warning' },
  archived: { label: 'Arsip', tone: 'neutral' },
}

const PAYMENTS: Record<string, StatusMeta> = {
  pending: { label: 'Menunggu', tone: 'warning' },
  processing: { label: 'Diproses', tone: 'info' },
  paid: { label: 'Lunas', tone: 'success' },
  failed: { label: 'Gagal', tone: 'error' },
  expired: { label: 'Kedaluwarsa', tone: 'neutral' },
  refunded: { label: 'Dikembalikan', tone: 'neutral' },
  partially_refunded: { label: 'Kembali Sebagian', tone: 'neutral' },
}

const SHIPMENTS: Record<string, StatusMeta> = {
  pending: { label: 'Menunggu', tone: 'neutral' },
  awaiting_wallet_balance: { label: 'Tahan Saldo Wallet', tone: 'warning' },
  booking: { label: 'Sedang Booking', tone: 'info' },
  booked: { label: 'Terbooking', tone: 'info' },
  picked_up: { label: 'Diambil Kurir', tone: 'info' },
  in_transit: { label: 'Dalam Perjalanan', tone: 'info' },
  delivered: { label: 'Terkirim', tone: 'success' },
  failed: { label: 'Gagal', tone: 'error' },
  cancelled: { label: 'Dibatalkan', tone: 'error' },
  returned: { label: 'Kembali', tone: 'neutral' },
}

const KYC: Record<string, StatusMeta> = {
  pending: { label: 'Menunggu Verifikasi', tone: 'warning' },
  in_review: { label: 'Ditinjau', tone: 'info' },
  verified: { label: 'Terverifikasi', tone: 'success' },
  rejected: { label: 'Ditolak', tone: 'error' },
  expired: { label: 'Kedaluwarsa', tone: 'neutral' },
}

export const PE_STATUS_META: Record<PEStatusEntity, Record<string, StatusMeta>> = {
  orders: ORDERS,
  stores: STORES,
  products: PRODUCTS,
  payments: PAYMENTS,
  shipments: SHIPMENTS,
  kyc: KYC,
}

/** Nilai verifikasi toko disandingkan di entity 'kyc' (pending/verified/rejected). */
export const STORE_VERIFICATION_META: Record<string, StatusMeta> = {
  pending: { label: 'Menunggu Verifikasi', tone: 'warning' },
  verified: { label: 'Terverifikasi', tone: 'success' },
  rejected: { label: 'Ditolak', tone: 'error' },
}

export function getStatusMeta(entity: PEStatusEntity, value: string): StatusMeta | undefined {
  return PE_STATUS_META[entity]?.[value]
}
