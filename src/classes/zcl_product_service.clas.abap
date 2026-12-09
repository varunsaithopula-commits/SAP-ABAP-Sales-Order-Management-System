CLASS zcl_product_service DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES tt_products TYPE STANDARD TABLE OF zproduct WITH DEFAULT KEY.

    METHODS create_product
      IMPORTING
        !is_product       TYPE zproduct
        !iv_commit        TYPE abap_bool DEFAULT abap_true
      RETURNING
        VALUE(rs_product) TYPE zproduct
      RAISING
        zcx_sales_error.

    METHODS get_product
      IMPORTING
        !iv_product_id    TYPE zde_prod_id
      RETURNING
        VALUE(rs_product) TYPE zproduct
      RAISING
        zcx_sales_error.

    METHODS update_price
      IMPORTING
        !iv_product_id TYPE zde_prod_id
        !iv_new_price  TYPE zde_price
        !iv_currency   TYPE waers OPTIONAL
        !iv_commit     TYPE abap_bool DEFAULT abap_true
      RAISING
        zcx_sales_error.

    METHODS adjust_stock
      IMPORTING
        !iv_product_id TYPE zde_prod_id
        !iv_delta_qty  TYPE zde_stock_qty
        !iv_commit     TYPE abap_bool DEFAULT abap_true
      RAISING
        zcx_sales_error.

    METHODS search_products
      IMPORTING
        !iv_product_id     TYPE zde_prod_id OPTIONAL
        !iv_name           TYPE zde_prod_name OPTIONAL
      RETURNING
        VALUE(rt_products) TYPE tt_products.

    METHODS product_exists
      IMPORTING
        !iv_product_id   TYPE zde_prod_id
      RETURNING
        VALUE(rv_exists) TYPE abap_bool.

  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS lock_product
      IMPORTING
        !iv_product_id TYPE zde_prod_id
      RAISING
        zcx_sales_error.

    METHODS unlock_product
      IMPORTING
        !iv_product_id TYPE zde_prod_id.
ENDCLASS.

CLASS zcl_product_service IMPLEMENTATION.

  METHOD create_product.
    IF is_product-product_id IS INITIAL.
      zcx_sales_error=>raise_msg( iv_msgno = '010' iv_msgv1 = '<BLANK>' ).
    ENDIF.

    IF product_exists( is_product-product_id ) = abap_true.
      zcx_sales_error=>raise_msg( iv_msgno = '011' iv_msgv1 = is_product-product_id ).
    ENDIF.

    IF is_product-unit_price <= 0.
      zcx_sales_error=>raise_msg( iv_msgno = '013' ).
    ENDIF.

    IF is_product-stock_quantity < 0.
      zcx_sales_error=>raise_msg( iv_msgno = '014' ).
    ENDIF.

    rs_product            = is_product.
    rs_product-client     = sy-mandt.
    rs_product-currency   = COND #( WHEN is_product-currency IS INITIAL THEN 'USD' ELSE is_product-currency ).
    rs_product-unit       = COND #( WHEN is_product-unit IS INITIAL THEN 'EA' ELSE is_product-unit ).
    rs_product-created_on = COND #( WHEN is_product-created_on IS INITIAL THEN sy-datum ELSE is_product-created_on ).

    INSERT zproduct FROM @rs_product.
    IF sy-subrc <> 0.
      zcx_sales_error=>raise_msg( iv_msgno = '031' iv_msgv1 = 'INSERT ZPRODUCT' ).
    ENDIF.

    IF iv_commit = abap_true.
      COMMIT WORK AND WAIT.
    ENDIF.
  ENDMETHOD.

  METHOD get_product.
    SELECT SINGLE *
      FROM zproduct
      WHERE product_id = @iv_product_id
      INTO @rs_product.

    IF sy-subrc <> 0.
      zcx_sales_error=>raise_msg( iv_msgno = '010' iv_msgv1 = iv_product_id ).
    ENDIF.
  ENDMETHOD.

  METHOD update_price.
    IF iv_new_price <= 0.
      zcx_sales_error=>raise_msg( iv_msgno = '013' ).
    ENDIF.

    lock_product( iv_product_id ).
    TRY.
        DATA(ls_product) = get_product( iv_product_id ).
        DATA(lv_curr)    = COND waers( WHEN iv_currency IS NOT INITIAL
                                       THEN iv_currency
                                       ELSE ls_product-currency ).

        UPDATE zproduct
          SET unit_price = @iv_new_price,
              currency   = @lv_curr
          WHERE product_id = @iv_product_id.

        IF sy-subrc <> 0.
          zcx_sales_error=>raise_msg( iv_msgno = '031' iv_msgv1 = 'UPDATE ZPRODUCT PRICE' ).
        ENDIF.

        IF iv_commit = abap_true.
          COMMIT WORK AND WAIT.
        ENDIF.
      CLEANUP.
        unlock_product( iv_product_id ).
    ENDTRY.
    unlock_product( iv_product_id ).
  ENDMETHOD.

  METHOD adjust_stock.
    lock_product( iv_product_id ).
    TRY.
        DATA(ls_product) = get_product( iv_product_id ).
        DATA(lv_new_qty) = ls_product-stock_quantity + iv_delta_qty.

        IF lv_new_qty < 0.
          DATA(lv_requested) = abs( iv_delta_qty ).
          zcx_sales_error=>raise_msg(
            iv_msgno = '015'
            iv_msgv1 = iv_product_id
            iv_msgv2 = ls_product-stock_quantity
            iv_msgv3 = lv_requested ).
        ENDIF.

        UPDATE zproduct
          SET stock_quantity = @lv_new_qty
          WHERE product_id = @iv_product_id.

        IF sy-subrc <> 0.
          zcx_sales_error=>raise_msg( iv_msgno = '031' iv_msgv1 = 'UPDATE ZPRODUCT STOCK' ).
        ENDIF.

        IF iv_commit = abap_true.
          COMMIT WORK AND WAIT.
        ENDIF.
      CLEANUP.
        unlock_product( iv_product_id ).
    ENDTRY.
    unlock_product( iv_product_id ).
  ENDMETHOD.

  METHOD search_products.
    IF iv_product_id IS NOT INITIAL.
      SELECT *
        FROM zproduct
        WHERE product_id = @iv_product_id
        INTO TABLE @rt_products.
    ELSE.
      SELECT *
        FROM zproduct
        ORDER BY product_id
        INTO TABLE @rt_products.
    ENDIF.

    IF iv_name IS NOT INITIAL.
      DELETE rt_products WHERE NOT ( product_name CS iv_name ).
    ENDIF.
  ENDMETHOD.

  METHOD product_exists.
    SELECT SINGLE @abap_true
      FROM zproduct
      WHERE product_id = @iv_product_id
      INTO @rv_exists.
  ENDMETHOD.

  METHOD lock_product.
    CALL FUNCTION 'ENQUEUE_EZ_PRODUCT'
      EXPORTING
        mode_zproduct  = 'E'
        client         = sy-mandt
        product_id     = iv_product_id
      EXCEPTIONS
        foreign_lock   = 1
        system_failure = 2
        OTHERS         = 3.
    IF sy-subrc <> 0.
      zcx_sales_error=>raise_msg(
        iv_msgno = '029'
        iv_msgv1 = 'Product'
        iv_msgv2 = iv_product_id ).
    ENDIF.
  ENDMETHOD.

  METHOD unlock_product.
    CALL FUNCTION 'DEQUEUE_EZ_PRODUCT'
      EXPORTING
        mode_zproduct = 'E'
        client        = sy-mandt
        product_id    = iv_product_id.
  ENDMETHOD.

ENDCLASS.
