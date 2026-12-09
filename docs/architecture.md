# System Architecture

The **SAP ABAP Sales Order Management System** follows a clean 3-layer architecture that separates UI presentation, business logic, and database persistence.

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

## Key Design Principles
- **Separation of Concerns**: Selection-screen reports delegate all validations, calculations, and Open SQL operations to `ZCL_*` service classes.
- **Structured Exception Handling**: `ZCX_SALES_ERROR` (`CX_STATIC_CHECK` + `IF_T100_MESSAGE`) ties business errors directly to message class `ZMSG_SALES`.
- **Concurrency & SAP LUW**: `ENQUEUE_EZ_PRODUCT` and `ENQUEUE_EZ_SALES_ORDER` prevent race conditions on stock and order updates; `COMMIT WORK AND WAIT` / `ROLLBACK WORK` ensure atomic header, item, and stock changes.
- **Target Compatibility**: Designed for SAP NetWeaver AS ABAP 7.40 SP08+ / 7.50+ / SAP S/4HANA On-Premise.
