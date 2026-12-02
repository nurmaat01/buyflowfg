# ER-диаграмма BuyFlow

```mermaid
erDiagram
  USERS ||--o| CUSTOMER_PROFILES : has
  DISCOUNT_TIERS ||--o{ CUSTOMER_PROFILES : assigns
  USERS ||--o{ ADDRESSES : owns
  PRODUCT_CATEGORIES o|--o{ PRODUCT_CATEGORIES : parent
  CURRENCIES ||--o{ CURRENCY_RATES : rate
  CURRENCIES ||--o{ INQUIRY_ITEMS : priced_in
  USERS ||--o{ INQUIRIES : submits
  STORES ||--o{ INQUIRIES : source
  INQUIRIES ||--|{ INQUIRY_ITEMS : contains
  PRODUCT_CATEGORIES o|--o{ INQUIRY_ITEMS : classifies
  INQUIRIES ||--o| ORDERS : converts_to
  USERS ||--o{ ORDERS : places
  ADDRESSES o|--o{ ORDERS : ships_to
  BUYER_TARIFFS o|--o{ ORDERS : prices
  ORDERS ||--|{ ORDER_ITEMS : contains
  INQUIRY_ITEMS ||--o{ ORDER_ITEMS : originates
  ORDERS ||--o{ PAYMENTS : paid_by
  PAYMENTS ||--o{ PAYMENT_EVENTS : receives
  ORDERS ||--o{ SHIPMENTS : shipped_as
  ORDERS ||--o{ ORDER_STATUS_HISTORY : records
  USERS o|--o{ ORDER_STATUS_HISTORY : changes

  USERS {
    bigint id PK
    text full_name
    text email UK
    text role
  }
  DISCOUNT_TIERS {
    bigint id PK
    text name UK
    numeric discount_rate
  }
  CUSTOMER_PROFILES {
    bigint user_id PK,FK
    bigint discount_tier_id FK
    text phone
  }
  ADDRESSES {
    bigint id PK
    bigint user_id FK
    text city
    text address_line
  }
  STORES {
    bigint id PK
    text name UK
    text base_url
  }
  PRODUCT_CATEGORIES {
    bigint id PK
    bigint parent_id FK
    text name UK
  }
  CURRENCIES {
    char code PK
    text name UK
    text symbol
  }
  CURRENCY_RATES {
    bigint id PK
    char currency_code
    numeric rate_to_kzt
    timestamptz effective_at
  }
  BUYER_TARIFFS {
    bigint id PK
    numeric service_fee
    numeric shipping_per_kg
    timestamptz active_from
  }
  INQUIRIES {
    bigint id PK
    bigint client_id FK
    bigint store_id FK
    text state
  }
  INQUIRY_ITEMS {
    bigint id PK
    bigint inquiry_id FK
    bigint category_id FK
    numeric unit_price
    char currency_code
  }
  ORDERS {
    bigint id PK
    bigint inquiry_id FK,UK
    bigint client_id FK
    text order_number UK
    numeric total_kzt
    text status
  }
  ORDER_ITEMS {
    bigint id PK
    bigint order_id FK
    bigint inquiry_item_id FK
    numeric unit_price_kzt
  }
  PAYMENTS {
    bigint id PK
    bigint order_id FK
    numeric amount_kzt
    text method
    text provider_transaction_id UK
    text status
  }
  PAYMENT_EVENTS {
    bigint id PK
    bigint payment_id FK
    text provider_event_id UK
    jsonb payload
  }
  SHIPMENTS {
    bigint id PK
    bigint order_id FK
    text tracking_number
    text carrier
  }
  ORDER_STATUS_HISTORY {
    bigint id PK
    bigint order_id FK
    bigint changed_by FK
    text old_status
    text new_status
  }
  DAILY_ORDER_METRICS {
    bigint id PK
    date report_date UK
    integer orders_count
    numeric paid_revenue_kzt
  }
```

The `currency_rates` and `buyer_tariffs` tables connect to calculated orders through the captured values and selected tariff. Order item prices are snapshots so a later exchange-rate update does not rewrite an existing order.
