# Installation & Execution Guide (Eclipse ADT)

## Prerequisites
- SAP NetWeaver AS ABAP 7.40 SP08+ / 7.50+ / SAP S/4HANA On-Premise
- Eclipse IDE with **ABAP Development Tools (ADT)**

## Activation Order
1. **Package**: Create package `Z_SALES_ORDER_MGMT` (or use `$TMP` for local testing).
2. **DDIC**:
   - Create and activate all Domains (`ZD_*`) and Data Elements (`ZDE_*`) from [ddic-specifications.md](ddic-specifications.md).
   - Create and activate tables in order: `ZCUSTOMER`, `ZPRODUCT`, `ZSALES_ORDER`, `ZSALES_ITEM` from `src/ddic/`.
   - Create Lock Objects `EZ_PRODUCT` and `EZ_SALES_ORDER` in `SE11`.
3. **Messaging & Number Range**:
   - Create Message Class `ZMSG_SALES` and Exception Class `ZCX_SALES_ERROR`.
   - Create Number Range `ZSO_ID` in `SNRO` with internal interval `01` (`0000000001`–`9999999999`).
4. **Service Classes**:
   - Activate `ZCL_CUSTOMER_SERVICE`, `ZCL_PRODUCT_SERVICE`, `ZCL_SALES_ORDER_SERVICE` (plus its Test Classes tab), and `ZCL_SALES_REPORT` from `src/classes/`.
5. **Executable Reports**:
   - Activate `ZR_CUSTOMER_MANAGEMENT`, `ZR_PRODUCT_MANAGEMENT`, `ZR_CREATE_SALES_ORDER`, `ZR_DISPLAY_SALES_ORDER`, `ZR_SALES_REPORT`, and `ZR_LOAD_SAMPLE_DATA` from `src/reports/`.

## Verification
1. Open `ZCL_SALES_ORDER_SERVICE` and press `Ctrl+Shift+F10` to run ABAP Unit tests.
2. Execute `ZR_LOAD_SAMPLE_DATA` (`F8`) to seed sample customers, products, and orders.
3. Run `ZR_SALES_REPORT` (`F8`) to explore all 6 ALV reports.
