# Test Cases & Scenarios

Automated ABAP Unit tests for these scenarios are implemented in `src/classes/zcl_sales_order_service.clas.testclasses.abap` (`ltc_sales_order_tests`).

| TC # | Scenario | Action | Expected Result |
| :---: | :--- | :--- | :--- |
| **TC01** | Create Customer | Run `ZR_CUSTOMER_MANAGEMENT` (Add) or `test_create_customer` | Customer saved in `ZCUSTOMER`; message `003`. |
| **TC02** | Create Product | Run `ZR_PRODUCT_MANAGEMENT` (Add) or `test_create_product` | Product saved in `ZPRODUCT`; price > 0 & stock >= 0 enforced. |
| **TC03** | Single-Item Order | Create order with 1 item (`test_create_single_order`) | Order created with `ZSO_ID` number; stock deducted. |
| **TC04** | Multi-Item Order | Create order with 2+ items (`test_create_multi_item_ord`) | Header `TOTAL_AMOUNT` equals sum of all `ITEM_TOTAL`s. |
| **TC05** | Insufficient Stock | Order qty > `STOCK_QUANTITY` (`test_insufficient_stock`) | Exception `ZMSG_SALES-015` raised; `ROLLBACK WORK` preserves stock. |
| **TC06** | Invalid Customer | Order with unknown `CUSTOMER_ID` (`test_invalid_customer`) | Exception `ZMSG_SALES-001` raised; no order created. |
| **TC07** | Invalid Product | Order with unknown `PRODUCT_ID` (`test_invalid_product`) | Exception `ZMSG_SALES-010` raised; no order created. |
| **TC08** | Cancel & Restore Stock | Cancel `NEW` or `CONFIRMED` order (`test_cancel_restores_stock`) | Status set to `CANCELLED`; item quantities restored to `ZPRODUCT`. |
| **TC09** | Double Cancel Blocked | Attempt to cancel an already `CANCELLED` order (`test_double_cancel_blocked`) | Blocked with exception `ZMSG_SALES-026`. |
| **TC10** | Sales Report Generation | Run `ZR_SALES_REPORT` or `test_sales_report` | ALV renders accurate totals, status icons, and excludes cancelled orders from revenue. |
