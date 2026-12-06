/**
 * GET /api/seller/snapshot — pintu data tunggal dashboard seller
 * (pola snapshot pranuxt: satu permintaan, builder server, DTO camelCase).
 * Baca melalui service key (bypass RLS) NAMUN identitas selalu dari JWT —
 * seller hanya melihat tokonya sendiri; RLS tetap mengunci akses klien langsung.
 */
import { ACTIVE_ORDER_STATUSES } from '#shared/constants/umkm'
import type {
  OrderRow, ProductRow, RecentOrderDto, SellerSnapshot, ShippingWalletRow, StoreDto, StoreRow,
} from '#shared/types/umkm'
import { requireUser } from '../../utils/auth'

export default defineEventHandler(async (event) => {
  const ctx = await requireUser(event)
  const supabase = useSupabaseServer()

  const fullName = (ctx.user.user_metadata?.full_name as string | undefined)
    ?? (ctx.user.user_metadata?.name as string | undefined)
    ?? ctx.email?.split('@')[0]
    ?? 'Seller'

  const storeQuery = await supabase
    .from('stores')
    .select('*')
    .eq('owner_user_id', ctx.userId)
    .maybeSingle()

  if (storeQuery.error) {
    throw createError({ statusCode: 500, statusMessage: 'BUSINESS_RULE', message: storeQuery.error.message })
  }
  const storeRow = storeQuery.data as StoreRow | null
  if (!storeRow) {
    const snapshot: SellerSnapshot = {
      profile: { fullName, email: ctx.email },
      store: null,
      wallet: null,
      stats: null,
      recentOrders: null,
    }
    return snapshot
  }

  // Join nama kota/provinsi untuk DTO.
  const [cityQuery, walletQuery, productCountQuery, ordersQuery] = await Promise.all([
    storeRow.city_id
      ? supabase.from('cities').select('name, province_id, provinces(name)').eq('id', storeRow.city_id).maybeSingle()
      : Promise.resolve({ data: null, error: null } as { data: { name: string, provinces: { name: string } | null } | null, error: null }),
    supabase.from('shipping_wallets').select('*').eq('store_id', storeRow.id).maybeSingle(),
    supabase.from('products').select('id', { count: 'exact', head: true }).eq('store_id', storeRow.id),
    supabase
      .from('orders')
      .select('id, order_number, grand_total, order_status, placed_at')
      .eq('store_id', storeRow.id)
      .order('placed_at', { ascending: false })
      .limit(20),
  ])

  const orders = (ordersQuery.data ?? []) as Pick<OrderRow, 'id' | 'order_number' | 'grand_total' | 'order_status' | 'placed_at'>[]
  const ordersByStatus: Record<string, number> = {}
  let completedRevenue = 0
  for (const order of orders) {
    ordersByStatus[order.order_status] = (ordersByStatus[order.order_status] ?? 0) + 1
    if (order.order_status === 'completed') completedRevenue += order.grand_total
  }

  const city = cityQuery.data as { name: string, provinces: { name: string } | null } | null
  const themeQuery = await supabase
    .from('store_theme_assignments')
    .select('store_themes(slug)')
    .eq('store_id', storeRow.id)
    .maybeSingle()
  const themeData = themeQuery.data as { store_themes: { slug: string } | null } | null

  const storeDto: StoreDto = {
    id: storeRow.id,
    storeName: storeRow.store_name,
    slug: storeRow.slug,
    description: storeRow.description,
    phone: storeRow.phone,
    addressDetail: storeRow.address_detail,
    cityName: city?.name ?? null,
    provinceName: city?.provinces?.name ?? null,
    storeStatus: storeRow.store_status,
    verificationStatus: storeRow.verification_status,
    themeSlug: themeData?.store_themes?.slug ?? null,
    createdAt: storeRow.created_at,
  }

  const snapshot: SellerSnapshot = {
    profile: { fullName, email: ctx.email },
    store: storeDto,
    wallet: {
      availableBalance: (walletQuery.data as ShippingWalletRow | null)?.available_balance ?? 0,
      walletStatus: (walletQuery.data as ShippingWalletRow | null)?.wallet_status ?? 'active',
    },
    stats: {
      productCount: productCountQuery.count ?? 0,
      ordersByStatus,
      activeOrders: ACTIVE_ORDER_STATUSES.reduce((sum, status) => sum + (ordersByStatus[status] ?? 0), 0),
      completedRevenue,
    },
    recentOrders: orders.slice(0, 5).map((order): RecentOrderDto => ({
      id: order.id,
      orderNumber: order.order_number,
      grandTotal: order.grand_total,
      orderStatus: order.order_status,
      placedAt: order.placed_at,
    })),
  }
  return snapshot
})
