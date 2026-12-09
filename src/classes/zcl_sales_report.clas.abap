CLASS zcl_sales_report DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES:
      tt_cust_range TYPE RANGE OF zde_cust_id,
      tt_prod_range TYPE RANGE OF zde_prod_id,
      tt_date_range TYPE RANGE OF zde_order_date,

      BEGIN OF ty_order_overview,
        status_icon   TYPE icon_d,
        order_id      TYPE zde_order_id,
        customer_id   TYPE zde_cust_id,
        customer_name TYPE zde_cust_name,
        order_date    TYPE zde_order_date,
        order_status  TYPE zde_order_status,
        total_amount  TYPE zde_total_amt,
        currency      TYPE waers,
        created_by    TYPE ernam,
      END OF ty_order_overview,
      tt_order_overview TYPE STANDARD TABLE OF ty_order_overview WITH DEFAULT KEY,

      BEGIN OF ty_customer_sales,
        customer_id   TYPE zde_cust_id,
        customer_name TYPE zde_cust_name,
        order_count   TYPE i,
        total_amount  TYPE zde_total_amt,
        currency      TYPE waers,
      END OF ty_customer_sales,
      tt_customer_sales TYPE STANDARD TABLE OF ty_customer_sales WITH DEFAULT KEY,

      BEGIN OF ty_product_sales,
        product_id   TYPE zde_prod_id,
        product_name TYPE zde_prod_name,
        total_qty    TYPE zde_order_qty,
        unit         TYPE meins,
        total_amount TYPE zde_total_amt,
        currency     TYPE waers,
      END OF ty_product_sales,
      tt_product_sales TYPE STANDARD TABLE OF ty_product_sales WITH DEFAULT KEY,

      BEGIN OF ty_monthly_sales,
        sales_month  TYPE c LENGTH 7,
        order_count  TYPE i,
        total_amount TYPE zde_total_amt,
        currency     TYPE waers,
      END OF ty_monthly_sales,
      tt_monthly_sales TYPE STANDARD TABLE OF ty_monthly_sales WITH DEFAULT KEY.

    METHODS get_all_sales_orders
      IMPORTING
        !it_cust_range   TYPE tt_cust_range OPTIONAL
        !it_date_range   TYPE tt_date_range OPTIONAL
      RETURNING
        VALUE(rt_result) TYPE tt_order_overview.

    METHODS get_customer_sales
      IMPORTING
        !it_cust_range   TYPE tt_cust_range OPTIONAL
        !it_date_range   TYPE tt_date_range OPTIONAL
      RETURNING
        VALUE(rt_result) TYPE tt_customer_sales.

    METHODS get_product_sales
      IMPORTING
        !it_prod_range   TYPE tt_prod_range OPTIONAL
        !it_date_range   TYPE tt_date_range OPTIONAL
      RETURNING
        VALUE(rt_result) TYPE tt_product_sales.

    METHODS get_monthly_sales
      IMPORTING
        !it_date_range   TYPE tt_date_range OPTIONAL
      RETURNING
        VALUE(rt_result) TYPE tt_monthly_sales.

    METHODS get_top_selling_products
      IMPORTING
        !iv_top_n        TYPE i DEFAULT 10
        !it_date_range   TYPE tt_date_range OPTIONAL
      RETURNING
        VALUE(rt_result) TYPE tt_product_sales.

    METHODS get_cancelled_orders
      IMPORTING
        !it_cust_range   TYPE tt_cust_range OPTIONAL
        !it_date_range   TYPE tt_date_range OPTIONAL
      RETURNING
        VALUE(rt_result) TYPE tt_order_overview.

  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS map_status_icon
      IMPORTING
        !iv_status     TYPE zde_order_status
      RETURNING
        VALUE(rv_icon) TYPE icon_d.
ENDCLASS.

CLASS zcl_sales_report IMPLEMENTATION.

  METHOD get_all_sales_orders.
    SELECT o~order_id,
           o~customer_id,
           c~customer_name,
           o~order_date,
           o~order_status,
           o~total_amount,
           o~currency,
           o~created_by
      FROM zsales_order AS o
      INNER JOIN zcustomer AS c
        ON c~customer_id = o~customer_id
      WHERE o~customer_id IN @it_cust_range
        AND o~order_date  IN @it_date_range
      ORDER BY o~order_date DESCENDING, o~order_id DESCENDING
      INTO CORRESPONDING FIELDS OF TABLE @rt_result.

    LOOP AT rt_result ASSIGNING FIELD-SYMBOL(<ls_row>).
      <ls_row>-status_icon = map_status_icon( <ls_row>-order_status ).
    ENDLOOP.
  ENDMETHOD.

  METHOD get_customer_sales.
    SELECT o~customer_id,
           c~customer_name,
           COUNT( DISTINCT o~order_id ) AS order_count,
           SUM( o~total_amount )        AS total_amount,
           o~currency
      FROM zsales_order AS o
      INNER JOIN zcustomer AS c
        ON c~customer_id = o~customer_id
      WHERE o~customer_id  IN @it_cust_range
        AND o~order_date   IN @it_date_range
        AND o~order_status <> @zcl_sales_order_service=>gc_status_cancelled
      GROUP BY o~customer_id, c~customer_name, o~currency
      ORDER BY total_amount DESCENDING
      INTO CORRESPONDING FIELDS OF TABLE @rt_result.
  ENDMETHOD.

  METHOD get_product_sales.
    SELECT i~product_id,
           p~product_name,
           SUM( i~quantity )   AS total_qty,
           i~unit,
           SUM( i~item_total ) AS total_amount,
           i~currency
      FROM zsales_item AS i
      INNER JOIN zsales_order AS o
        ON o~order_id = i~order_id
      INNER JOIN zproduct AS p
        ON p~product_id = i~product_id
      WHERE i~product_id   IN @it_prod_range
        AND o~order_date   IN @it_date_range
        AND o~order_status <> @zcl_sales_order_service=>gc_status_cancelled
      GROUP BY i~product_id, p~product_name, i~unit, i~currency
      ORDER BY total_amount DESCENDING
      INTO CORRESPONDING FIELDS OF TABLE @rt_result.
  ENDMETHOD.

  METHOD get_monthly_sales.
    SELECT order_date, total_amount, currency
      FROM zsales_order
      WHERE order_date   IN @it_date_range
        AND order_status <> @zcl_sales_order_service=>gc_status_cancelled
      ORDER BY order_date
      INTO TABLE @DATA(lt_orders).

    LOOP AT lt_orders INTO DATA(ls_ord)
      GROUP BY ( month    = |{ ls_ord-order_date(4) }-{ ls_ord-order_date+4(2) }|
                 currency = ls_ord-currency )
      INTO DATA(ls_group).

      DATA(ls_month) = VALUE ty_monthly_sales(
        sales_month = ls_group-month
        currency    = ls_group-currency ).

      LOOP AT GROUP ls_group INTO DATA(ls_member).
        ls_month-order_count  = ls_month-order_count + 1.
        ls_month-total_amount = ls_month-total_amount + ls_member-total_amount.
      ENDLOOP.

      APPEND ls_month TO rt_result.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_top_selling_products.
    rt_result = get_product_sales( it_date_range = it_date_range ).
    SORT rt_result BY total_qty DESCENDING total_amount DESCENDING.

    IF iv_top_n > 0 AND lines( rt_result ) > iv_top_n.
      DELETE rt_result FROM iv_top_n + 1.
    ENDIF.
  ENDMETHOD.

  METHOD get_cancelled_orders.
    rt_result = get_all_sales_orders(
      it_cust_range = it_cust_range
      it_date_range = it_date_range ).

    DELETE rt_result WHERE order_status <> zcl_sales_order_service=>gc_status_cancelled.
  ENDMETHOD.

  METHOD map_status_icon.
    CASE iv_status.
      WHEN zcl_sales_order_service=>gc_status_completed.
        rv_icon = '@08@'.
      WHEN zcl_sales_order_service=>gc_status_confirmed
        OR zcl_sales_order_service=>gc_status_new.
        rv_icon = '@09@'.
      WHEN zcl_sales_order_service=>gc_status_cancelled.
        rv_icon = '@0A@'.
    ENDCASE.
  ENDMETHOD.

ENDCLASS.
