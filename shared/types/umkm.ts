/**
 * Kontrak data domain UMKM.ID (pola desain dasar):
 * - *Row  : bentuk PERSIS baris Supabase (snake_case, uuid, ISO timestamp,
 *           uang integer rupiah, status lowercase) — seed/mock dapat
 *           ditempel ke database tanpa diubah.
 * - *Dto  : bentuk konsumsi UI (camelCase), hasil join di server.
 */
import type { OrderStatus } from '#shared/constants/umkm'

/* =========================== BARIS SUPABASE =========================== */

export interface ProfileRow {
  id: string
  full_name: string | null
  username: string | null
  email: string | null
  phone: string | null
  avatar_path: string | null
  date_of_birth: string | null
  account_status: 'active' | 'suspended' | 'deactivated'
  email_verified_at: string | null
  phone_verified_at: string | null
  created_at: string
  updated_at: string
}

export interface UserRoleRow {
  id: string
  user_id: string
  role: 'buyer' | 'seller' | 'admin' | 'finance' | 'trust' | 'operations' | 'advertiser'
  is_active: boolean
  created_at: string
}

export interface ProvinceRow {
  id: string
  code: string
  name: string
  is_active: boolean
}

export interface CityRow {
  id: string
  province_id: string
  code: string
  name: string
  city_type: 'kabupaten' | 'kota' | null
  is_active: boolean
}

export interface StoreRow {
  id: string
  owner_user_id: string
  store_name: string
  slug: string
  description: string | null
  logo_path: string | null
  banner_path: string | null
  email: string | null
  phone: string | null
  province_id: string | null
  city_id: string | null
  district_id: string | null
  village_id: string | null
  postal_code: string | null
  address_detail: string | null
  latitude: string | null
  longitude: string | null
  store_status: 'draft' | 'active' | 'suspended' | 'closed'
  verification_status: 'pending' | 'verified' | 'rejected'
  published_at: string | null
  created_at: string
  updated_at: string
}

export interface StoreThemeRow {
  id: string
  name: string
  slug: string
  description: string | null
  preview_image_path: string | null
  configuration: Record<string, unknown>
  is_active: boolean
  created_at: string
}

export interface StoreThemeAssignmentRow {
  id: string
  store_id: string
  theme_id: string
  customization: Record<string, unknown>
  published_at: string | null
  updated_at: string
}

export interface ProductRow {
  id: string
  store_id: string
  category_id: string | null
  name: string
  slug: string
  description: string | null
  sku: string | null
  product_type: 'simple' | 'variable'
  condition: 'new' | 'used'
  status: 'draft' | 'active' | 'inactive' | 'archived'
  moderation_status: 'pending' | 'approved' | 'rejected'
  weight_gram: number
  is_featured: boolean
  published_at: string | null
  created_at: string
  updated_at: string
}

export interface ProductVariantRow {
  id: string
  product_id: string
  variant_name: string
  sku: string | null
  price: number
  compare_at_price: number | null
  stock_quantity: number
  reserved_quantity: number
  is_active: boolean
  created_at: string
  updated_at: string
}

export interface OrderRow {
  id: string
  order_number: string
  checkout_session_id: string | null
  buyer_user_id: string
  store_id: string
  shipping_address_snapshot: Record<string, unknown>
  subtotal: number
  discount_total: number
  shipping_cost: number
  grand_total: number
  order_status: OrderStatus
  payment_status: string
  fulfillment_status: string
  notes: string | null
  placed_at: string
  completed_at: string | null
  cancelled_at: string | null
  created_at: string
  updated_at: string
}

export interface ShippingWalletRow {
  id: string
  store_id: string
  available_balance: number
  ledger_balance: number
  wallet_status: 'active' | 'frozen' | 'closed'
  created_at: string
  updated_at: string
}

/* =============================== DTO =============================== */

export interface CityDto {
  id: string
  code: string
  name: string
  provinceId: string
  provinceName: string
}

export interface ThemeDto {
  slug: string
  name: string
  description: string
  configuration: Record<string, unknown>
}

export interface ReferenceDto {
  cities: CityDto[]
  themes: ThemeDto[]
  categories: CategoryDto[]
  reservedSlugs: string[]
}

/** Kategori root untuk katalog produk (public.categories, baca publik). */
export interface CategoryDto {
  id: string
  name: string
  slug: string
}

/** Produk untuk daftar katalog seller — harga/stok dari varian pertama aktif. */
export interface ProductDto {
  id: string
  name: string
  slug: string
  description: string | null
  sku: string | null
  condition: ProductRow['condition']
  status: ProductRow['status']
  moderationStatus: ProductRow['moderation_status']
  categoryId: string | null
  categoryName: string | null
  price: number
  compareAtPrice: number | null
  stock: number
  weightGram: number
  publishedAt: string | null
  updatedAt: string
}

/** Payload tambahan form edit — varian "Standar". */
export interface ProductDetailDto extends ProductDto {
  storeId: string
  variantId: string | null
  variantSku: string | null
}

export interface StoreDto {
  id: string
  storeName: string
  slug: string
  description: string | null
  phone: string | null
  addressDetail: string | null
  cityName: string | null
  provinceName: string | null
  storeStatus: StoreRow['store_status']
  verificationStatus: StoreRow['verification_status']
  themeSlug: string | null
  createdAt: string
}

export interface RecentOrderDto {
  id: string
  orderNumber: string
  grandTotal: number
  orderStatus: OrderStatus
  placedAt: string
}

export interface SellerSnapshot {
  profile: { fullName: string, email: string | null }
  store: StoreDto | null
  wallet: { availableBalance: number, walletStatus: string } | null
  stats: {
    productCount: number
    ordersByStatus: Record<string, number>
    activeOrders: number
    completedRevenue: number
  } | null
  recentOrders: RecentOrderDto[] | null
}
