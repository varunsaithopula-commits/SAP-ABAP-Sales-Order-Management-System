# Database Schema & Entity Relationship Diagram

All custom tables are client-dependent (`CLIENT` / `MANDT`) transparent tables with explicit currency (`WAERS`) and unit of measure (`MEINS`) reference fields.

```mermaid
erDiagram
    ZCUSTOMER {
        MANDT client PK
        ZDE_CUST_ID customer_id PK
        ZDE_CUST_NAME customer_name
        ZDE_EMAIL email
        ZDE_PHONE phone
        ZDE_ADDRESS address
        ZDE_CITY city
        ZDE_CREATED_ON created_on
    }

    ZPRODUCT {
        MANDT client PK
        ZDE_PROD_ID product_id PK
        ZDE_PROD_NAME product_name
        ZDE_PROD_DESC description
        ZDE_PRICE unit_price
        WAERS currency
        ZDE_STOCK_QTY stock_quantity
        MEINS unit
        ZDE_CREATED_ON created_on
    }

    ZSALES_ORDER {
        MANDT client PK
        ZDE_ORDER_ID order_id PK
        ZDE_CUST_ID customer_id FK
        ZDE_ORDER_DATE order_date
        ZDE_TOTAL_AMT total_amount
        WAERS currency
        ZDE_ORDER_STATUS order_status
        ERNAM created_by
        ZDE_CREATED_ON created_on
    }

    ZSALES_ITEM {
        MANDT client PK
        ZDE_ORDER_ID order_id PK, FK
        ZDE_ITEM_NO item_number PK
        ZDE_PROD_ID product_id FK
        ZDE_ORDER_QTY quantity
        MEINS unit
        ZDE_PRICE unit_price
        ZDE_ITEM_TOTAL item_total
        WAERS currency
    }

    ZCUSTOMER ||--o{ ZSALES_ORDER : "places (CUSTOMER_ID)"
    ZSALES_ORDER ||--|{ ZSALES_ITEM : "contains (ORDER_ID)"
    ZPRODUCT ||--o{ ZSALES_ITEM : "referenced in (PRODUCT_ID)"
```

## Relationships
1. **`ZCUSTOMER` -> `ZSALES_ORDER` (1:N)**: Foreign key on `CUSTOMER_ID`.
2. **`ZSALES_ORDER` -> `ZSALES_ITEM` (1:N)**: Composite key `(CLIENT, ORDER_ID, ITEM_NUMBER)` with foreign key on `ORDER_ID`.
3. **`ZPRODUCT` -> `ZSALES_ITEM` (1:N)**: Foreign key on `PRODUCT_ID`. `UNIT_PRICE` and `CURRENCY` are snapshotted onto `ZSALES_ITEM` at order creation time.
