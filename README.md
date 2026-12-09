# SAP ABAP Sales Order Management System

A complete, end-to-end **Sales Order Management System** built with **Object-Oriented SAP ABAP**, **ABAP Dictionary (DDIC)**, **Open SQL**, **SAP LUW & Lock Objects**, **SALV (`CL_SALV_TABLE`)**, and **ABAP Unit** in **Eclipse ADT**.

---

## Project Overview

This system models a real-world SAP order-to-cash backend and reporting workflow: managing customer and product master data, creating multi-item sales orders with automatic numbering and real-time stock validation, managing order lifecycle transitions (`NEW`, `CONFIRMED`, `COMPLETED`, `CANCELLED`) with stock restoration on cancellation, and generating 6 interactive ALV analytical reports.

---

## Key Features

- **Customer Management**: Add, update, and search customers by ID or case-insensitive name with ALV output.
- **Product Management**: Maintain product catalog, unit prices, and concurrency-safe stock quantities.
- **Sales Order Processing**: Auto-generated 10-digit order IDs (`ZSO_ID`), multi-item order creation, automatic price lookup, item/header total calculation, and atomic `COMMIT WORK AND WAIT` / `ROLLBACK WORK` transaction handling.
- **Order Lifecycle & Stock Restoration**: Search orders by ID, customer, or date; double-click an order in ALV to inspect line items in a popup; transition statuses; and automatically restore stock when cancelling valid orders.
- **ALV Reporting Dashboard**: 6 analytical views with traffic-light status icons, currency/quantity formatting, totals, sorting, filtering, and export.
- **ABAP Unit Test Suite**: 10 automated unit tests covering positive flows, validations, stock rollback, and reporting.

---

## Technologies Used

- **Language**: Modern SAP ABAP (compatible with NetWeaver AS ABAP 7.40 SP08+ / 7.50+ / S/4HANA On-Premise)
- **IDE**: Eclipse IDE with SAP ABAP Development Tools (ADT)
- **Database**: SAP HANA / ABAP Dictionary Transparent Tables (`Z*`) + Open SQL
- **Architecture**: Object-Oriented ABAP (`ZCL_*`, `ZCX_*`, `IF_T100_MESSAGE`)
- **UI & Reporting**: Selection Screens (`SELECTION-SCREEN`) & `CL_SALV_TABLE` (SALV)
- **Concurrency & Numbering**: SAP Lock Objects (`ENQUEUE` / `DEQUEUE`) & Number Range (`SNRO` / `NUMBER_GET_NEXT`)
- **Testing**: ABAP Unit (`CL_ABAP_UNIT_ASSERT`)

---

## 3-Layer Architecture

```mermaid
flowchart TD
    subgraph UI["Presentation Layer (Executable Reports & ALV)"]
        R1["ZR_CUSTOMER_MANAGEMENT"]
        R2["ZR_PRODUCT_MANAGEMENT"]
        R3["ZR_CREATE_SALES_ORDER"]
        R4["ZR_DISPLAY_SALES_ORDER"]
        R5["ZR_SALES_REPORT"]
    end

    subgraph BL["Business Logic Layer (OO ABAP Services)"]
        S1["ZCL_CUSTOMER_SERVICE"]
        S2["ZCL_PRODUCT_SERVICE"]
        S3["ZCL_SALES_ORDER_SERVICE"]
        S4["ZCL_SALES_REPORT"]
        EX["ZCX_SALES_ERROR + ZMSG_SALES"]
    end

    subgraph DB["Persistence & Locking Layer (DDIC & SAP LUW)"]
        T1["ZCUSTOMER"]
        T2["ZPRODUCT"]
        T3["ZSALES_ORDER"]
        T4["ZSALES_ITEM"]
        NR["Number Range: ZSO_ID"]
        LK["Lock Objects: EZ_PRODUCT / EZ_SALES_ORDER"]
    end

    R1 --> S1
    R2 --> S2
    R3 --> S3
    R4 --> S3
    R5 --> S4

    S1 --> T1
    S2 --> T2
    S3 --> T1
    S3 --> T2
    S3 --> T3
    S3 --> T4
    S3 --> NR
    S3 --> LK
    S4 --> T1
    S4 --> T2
    S4 --> T3
    S4 --> T4

    S1 -.-> EX
    S2 -.-> EX
    S3 -.-> EX
```

See [docs/architecture.md](docs/architecture.md) for full architectural notes.

---

## Database Schema & ERD

```mermaid
erDiagram
    ZCUSTOMER ||--o{ ZSALES_ORDER : "places (CUSTOMER_ID)"
    ZSALES_ORDER ||--|{ ZSALES_ITEM : "contains (ORDER_ID)"
    ZPRODUCT ||--o{ ZSALES_ITEM : "referenced in (PRODUCT_ID)"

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
```

See [docs/database-schema.md](docs/database-schema.md) and [docs/ddic-specifications.md](docs/ddic-specifications.md).

---

## ABAP Repository Objects

| Category | Objects | Location |
| :--- | :--- | :--- |
| **Database Tables** | `ZCUSTOMER`, `ZPRODUCT`, `ZSALES_ORDER`, `ZSALES_ITEM` | [src/ddic/](src/ddic/) |
| **Domains & Data Elements** | `ZD_*`, `ZDE_*` | [docs/ddic-specifications.md](docs/ddic-specifications.md) |
| **Lock Objects & Number Range** | `EZ_PRODUCT`, `EZ_SALES_ORDER`, `ZSO_ID` | [docs/ddic-specifications.md](docs/ddic-specifications.md) |
| **Message & Exception Classes** | `ZMSG_SALES`, `ZCX_SALES_ERROR` | [src/classes/zcx_sales_error.clas.abap](src/classes/zcx_sales_error.clas.abap) |
| **Service Classes** | `ZCL_CUSTOMER_SERVICE`, `ZCL_PRODUCT_SERVICE`, `ZCL_SALES_ORDER_SERVICE`, `ZCL_SALES_REPORT` | [src/classes/](src/classes/) |
| **Executable Reports** | `ZR_CUSTOMER_MANAGEMENT`, `ZR_PRODUCT_MANAGEMENT`, `ZR_CREATE_SALES_ORDER`, `ZR_DISPLAY_SALES_ORDER`, `ZR_SALES_REPORT`, `ZR_LOAD_SAMPLE_DATA` | [src/reports/](src/reports/) |

---

## Functional Modules

### Customer Management
Implemented in [ZCL_CUSTOMER_SERVICE](src/classes/zcl_customer_service.clas.abap) and [ZR_CUSTOMER_MANAGEMENT](src/reports/zr_customer_management.prog.abap): add, update, and search customers with ALV display.

### Product Management
Implemented in [ZCL_PRODUCT_SERVICE](src/classes/zcl_product_service.clas.abap) and [ZR_PRODUCT_MANAGEMENT](src/reports/zr_product_management.prog.abap): add products, update prices, adjust stock with `ENQUEUE_EZ_PRODUCT`, and display catalog in ALV.

### Sales Order Processing
Implemented in [ZCL_SALES_ORDER_SERVICE](src/classes/zcl_sales_order_service.clas.abap), [ZR_CREATE_SALES_ORDER](src/reports/zr_create_sales_order.prog.abap), and [ZR_DISPLAY_SALES_ORDER](src/reports/zr_display_sales_order.prog.abap):
- Validates customer, product, quantity (`> 0`), price (`> 0`), stock availability, and total consistency.
- Uses `NUMBER_GET_NEXT` (`ZSO_ID`) and `ENQUEUE_EZ_SALES_ORDER`.
- Restores stock on valid cancellations and blocks modifications on `COMPLETED` or `CANCELLED` orders.

### ALV Reporting Features
Implemented in [ZCL_SALES_REPORT](src/classes/zcl_sales_report.clas.abap) and [ZR_SALES_REPORT](src/reports/zr_sales_report.prog.abap):
1. All Sales Orders (with status traffic-light icons)
2. Customer-Wise Sales Summary
3. Product-Wise Sales Summary
4. Monthly Sales Summary (`YYYY-MM`)
5. Top-N Selling Products
6. Cancelled Sales Orders

---

## ABAP Unit Testing

The local test class `ltc_sales_order_tests` in [zcl_sales_order_service.clas.testclasses.abap](src/classes/zcl_sales_order_service.clas.testclasses.abap) provides 10 test methods covering customer/product creation, single & multi-item orders, insufficient stock, invalid IDs, cancellation stock restoration, double-cancellation prevention, and reporting. Run via `Ctrl+Shift+F10` in Eclipse ADT.

See [docs/test-cases.md](docs/test-cases.md) for the complete test matrix.

---

## Installation & Setup Instructions

Follow the step-by-step activation order in [docs/installation-guide.md](docs/installation-guide.md):
1. Create and activate DDIC Domains, Data Elements, Tables, and Lock Objects (`SE11`).
2. Create Message Class `ZMSG_SALES`, Exception Class `ZCX_SALES_ERROR`, and Number Range `ZSO_ID` (`SNRO`).
3. Activate Service Classes (`ZCL_*`) and Executable Reports (`ZR_*`).
4. Run `ZR_LOAD_SAMPLE_DATA` to populate sample master and transactional data.

---

## Screenshots

No screenshots have been added yet. Capture screenshots from your Eclipse ADT and SAP GUI sessions, save them under [screenshots/](screenshots/), and link them here.

---

## Project Development Phases

- **Phase 1**: Architecture, ERD, Development Roadmap & System Setup
- **Phase 2**: ABAP Dictionary (Domains, Data Elements, Tables, Lock Objects)
- **Phase 3**: Message Class, Exception Class & Number Range
- **Phase 4**: Customer & Product Master Data Services and Reports
- **Phase 5**: Sales Order Service & Transaction Reports
- **Phase 6**: Sales Analytics & ALV Reporting Dashboard
- **Phase 7**: ABAP Unit Tests, Sample Data Loader & Documentation
