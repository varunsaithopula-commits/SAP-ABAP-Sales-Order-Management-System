# Functional & Technical Specifications

## Functional Modules
1. **Customer Management (`ZCL_CUSTOMER_SERVICE`, `ZR_CUSTOMER_MANAGEMENT`)**
   - Create, update, and search customers by ID or name (case-insensitive substring match).
   - ALV display via `CL_SALV_TABLE`.
2. **Product Management (`ZCL_PRODUCT_SERVICE`, `ZR_PRODUCT_MANAGEMENT`)**
   - Create products with positive unit price and non-negative stock.
   - Update unit price and adjust stock quantities safely using `ENQUEUE_EZ_PRODUCT`.
3. **Sales Order Creation (`ZCL_SALES_ORDER_SERVICE`, `ZR_CREATE_SALES_ORDER`)**
   - Generates unique order IDs via `NUMBER_GET_NEXT` (`ZSO_ID`).
   - Supports multiple line items per order, fetches product prices, computes item & header totals, validates stock, and commits atomically (rolling back all stock deductions on error).
4. **Sales Order Management (`ZCL_SALES_ORDER_SERVICE`, `ZR_DISPLAY_SALES_ORDER`)**
   - Search orders by Order ID, Customer ID, and Order Date (`SELECT-OPTIONS`).
   - Double-click an ALV order row to inspect line items in a popup ALV.
   - Manage statuses (`NEW`, `CONFIRMED`, `COMPLETED`, `CANCELLED`).
   - Cancelling an order restores stock quantities; completed or already-cancelled orders cannot be modified.
5. **Sales Reporting (`ZCL_SALES_REPORT`, `ZR_SALES_REPORT`)**
   - 6 ALV views: All Sales Orders, Customer-Wise Sales, Product-Wise Sales, Monthly Sales Summary, Top-N Selling Products, and Cancelled Orders.
   - Includes status traffic-light icons, currency/unit linking, totals, sorting, filtering, and export.
