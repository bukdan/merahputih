/**
 * Konstanta domain UMKM.ID — status cermin CHECK constraint database.
 * Konvensi UMKM.id: kode status lowercase snake_case (mengikuti DB),
 * berbeda dari UPPERCASE PEKERJA EVENT — ikuti DB masing-masing.
 */

export const ORDER_STATUS = [
  'pending_payment',
  'paid',
  'processing',
  'ready_to_ship',
  'shipped',
  'delivered',
  'completed',
  'cancelled',
  'refunded',
] as const

export type OrderStatus = typeof ORDER_STATUS[number]

/** Transisi sah order_status — guard UI; keputusan final dijaga ulang RPC server. */
export const ORDER_STATUS_TRANSITIONS: Record<OrderStatus, readonly OrderStatus[]> = {
  pending_payment: ['paid', 'cancelled'],
  paid: ['processing', 'refunded', 'cancelled'],
  processing: ['ready_to_ship', 'cancelled'],
  ready_to_ship: ['shipped'],
  shipped: ['delivered'],
  delivered: ['completed'],
  completed: [],
  cancelled: [],
  refunded: [],
}

export function canTransition(from: OrderStatus, to: OrderStatus): boolean {
  return ORDER_STATUS_TRANSITIONS[from]?.includes(to) ?? false
}

/** Status pesanan yang dianggap "aktif" pada dashboard seller. */
export const ACTIVE_ORDER_STATUSES: readonly OrderStatus[] = [
  'paid',
  'processing',
  'ready_to_ship',
  'shipped',
]
