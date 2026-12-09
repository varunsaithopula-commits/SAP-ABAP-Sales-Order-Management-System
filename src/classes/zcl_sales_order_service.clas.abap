CLASS zcl_sales_order_service DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    CONSTANTS:
      gc_status_new       TYPE zde_order_status VALUE 'NEW',
      gc_status_confirmed TYPE zde_order_status VALUE 'CONFIRMED',
      gc_status_cancelled TYPE zde_order_status VALUE 'CANCELLED',
      gc_status_completed TYPE zde_order_status VALUE 'COMPLETED'.

    TYPES:
      BEGIN OF ty_order_item_input,
        product_id TYPE zde_prod_id,
        quantity   TYPE zde_order_qty,
      END OF ty_order_item_input,
      tt_order_item_input TYPE STANDARD TABLE OF ty_order_item_input WITH DEFAULT KEY,
      tt_sales_orders     TYPE STANDARD TABLE OF zsales_order WITH DEFAULT KEY,
      tt_sales_items      TYPE STANDARD TABLE OF zsales_item WITH DEFAULT KEY,
      tt_order_id_range   TYPE RANGE OF zde_order_id,
      tt_cust_id_range    TYPE RANGE OF zde_cust_id,
      tt_date_range       TYPE RANGE OF zde_order_date.

    METHODS constructor
      IMPORTING
        !io_customer_svc TYPE REF TO zcl_customer_service OPTIONAL
        !io_product_svc  TYPE REF TO zcl_product_service OPTIONAL.

    METHODS create_order
      IMPORTING
        !iv_customer_id TYPE zde_cust_id
        !iv_order_date  TYPE zde_order_date DEFAULT sy-datum
        !it_items       TYPE tt_order_item_input
        !iv_commit      TYPE abap_bool DEFAULT abap_true
      EXPORTING
        !es_header      TYPE zsales_order
        !et_items       TYPE tt_sales_items
      RAISING
        zcx_sales_error.

    METHODS get_order
      IMPORTING
        !iv_order_id TYPE zde_order_id
      EXPORTING
        !es_header   TYPE zsales_order
        !et_items    TYPE tt_sales_items
      RAISING
        zcx_sales_error.

    METHODS search_orders
      IMPORTING
        !it_order_id_range TYPE tt_order_id_range OPTIONAL
        !it_cust_id_range  TYPE tt_cust_id_range OPTIONAL
        !it_date_range     TYPE tt_date_range OPTIONAL
      RETURNING
        VALUE(rt_orders)   TYPE tt_sales_orders.

    METHODS update_order
      IMPORTING
        !iv_order_id   TYPE zde_order_id
        !iv_new_date   TYPE zde_order_date OPTIONAL
        !iv_new_status TYPE zde_order_status OPTIONAL
        !iv_commit     TYPE abap_bool DEFAULT abap_true
      RAISING
        zcx_sales_error.

    METHODS cancel_order
      IMPORTING
        !iv_order_id TYPE zde_order_id
        !iv_commit   TYPE abap_bool DEFAULT abap_true
      RAISING
        zcx_sales_error.

  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA mo_cust_svc TYPE REF TO zcl_customer_service.
    DATA mo_prod_svc TYPE REF TO zcl_product_service.

    METHODS get_next_order_id
      RETURNING
        VALUE(rv_order_id) TYPE zde_order_id
      RAISING
        zcx_sales_error.

    METHODS lock_order
      IMPORTING
        !iv_order_id TYPE zde_order_id
      RAISING
        zcx_sales_error.

    METHODS unlock_order
      IMPORTING
        !iv_order_id TYPE zde_order_id.
ENDCLASS.

CLASS zcl_sales_order_service IMPLEMENTATION.

  METHOD constructor.
    mo_cust_svc = COND #( WHEN io_customer_svc IS BOUND
                          THEN io_customer_svc
                          ELSE NEW zcl_customer_service( ) ).
    mo_prod_svc = COND #( WHEN io_product_svc IS BOUND
                          THEN io_product_svc
                          ELSE NEW zcl_product_service( ) ).
  ENDMETHOD.

  METHOD create_order.
    CLEAR: es_header, et_items.

    IF mo_cust_svc->customer_exists( iv_customer_id ) = abap_false.
      zcx_sales_error=>raise_msg( iv_msgno = '001' iv_msgv1 = iv_customer_id ).
    ENDIF.

    IF it_items IS INITIAL.
      zcx_sales_error=>raise_msg( iv_msgno = '025' ).
    ENDIF.

    DATA(lv_order_id) = get_next_order_id( ).
    DATA(lv_item_no)  = CONV zde_item_no( 0 ).
    DATA(lv_total)    = CONV zde_total_amt( 0 ).
    DATA(lv_currency) = CONV waers( 'USD' ).

    TRY.
        LOOP AT it_items INTO DATA(ls_input).
          IF ls_input-quantity <= 0.
            zcx_sales_error=>raise_msg( iv_msgno = '024' ).
          ENDIF.

          DATA(ls_prod) = mo_prod_svc->get_product( ls_input-product_id ).
          IF ls_prod-unit_price <= 0.
            zcx_sales_error=>raise_msg( iv_msgno = '013' ).
          ENDIF.

          DATA(lv_deduct) = CONV zde_stock_qty( -1 * ls_input-quantity ).
          mo_prod_svc->adjust_stock(
            iv_product_id = ls_input-product_id
            iv_delta_qty  = lv_deduct
            iv_commit     = abap_false ).

          lv_item_no = lv_item_no + 10.
          DATA(lv_item_total) = CONV zde_item_total( ls_input-quantity * ls_prod-unit_price ).
          lv_total    = lv_total + lv_item_total.
          lv_currency = ls_prod-currency.

          APPEND VALUE zsales_item(
            client      = sy-mandt
            order_id    = lv_order_id
            item_number = lv_item_no
            product_id  = ls_input-product_id
            quantity    = ls_input-quantity
            unit        = ls_prod-unit
            unit_price  = ls_prod-unit_price
            item_total  = lv_item_total
            currency    = ls_prod-currency ) TO et_items.
        ENDLOOP.

        DATA(lv_sum_check) = REDUCE zde_total_amt(
          INIT sum = CONV zde_total_amt( 0 )
          FOR ls_it IN et_items
          NEXT sum = sum + ls_it-item_total ).

        IF lv_total <> lv_sum_check.
          zcx_sales_error=>raise_msg(
            iv_msgno = '028'
            iv_msgv1 = lv_total
            iv_msgv2 = lv_sum_check ).
        ENDIF.

        es_header = VALUE zsales_order(
          client       = sy-mandt
          order_id     = lv_order_id
          customer_id  = iv_customer_id
          order_date   = iv_order_date
          total_amount = lv_total
          currency     = lv_currency
          order_status = gc_status_new
          created_by   = sy-uname
          created_on   = sy-datum ).

        INSERT zsales_order FROM @es_header.
        IF sy-subrc <> 0.
          zcx_sales_error=>raise_msg( iv_msgno = '031' iv_msgv1 = 'INSERT ZSALES_ORDER' ).
        ENDIF.

        INSERT zsales_item FROM TABLE @et_items.
        IF sy-subrc <> 0.
          zcx_sales_error=>raise_msg( iv_msgno = '031' iv_msgv1 = 'INSERT ZSALES_ITEM' ).
        ENDIF.

        IF iv_commit = abap_true.
          COMMIT WORK AND WAIT.
        ENDIF.

      CATCH zcx_sales_error INTO DATA(lo_ex).
        ROLLBACK WORK.
        RAISE EXCEPTION lo_ex.
    ENDTRY.
  ENDMETHOD.

  METHOD get_order.
    CLEAR: es_header, et_items.

    SELECT SINGLE *
      FROM zsales_order
      WHERE order_id = @iv_order_id
      INTO @es_header.

    IF sy-subrc <> 0.
      zcx_sales_error=>raise_msg( iv_msgno = '020' iv_msgv1 = iv_order_id ).
    ENDIF.

    SELECT *
      FROM zsales_item
      WHERE order_id = @iv_order_id
      ORDER BY item_number
      INTO TABLE @et_items.
  ENDMETHOD.

  METHOD search_orders.
    SELECT *
      FROM zsales_order
      WHERE order_id    IN @it_order_id_range
        AND customer_id IN @it_cust_id_range
        AND order_date  IN @it_date_range
      ORDER BY order_date DESCENDING, order_id DESCENDING
      INTO TABLE @rt_orders.
  ENDMETHOD.

  METHOD update_order.
    lock_order( iv_order_id ).
    TRY.
        get_order( EXPORTING iv_order_id = iv_order_id
                   IMPORTING es_header   = DATA(ls_header) ).

        IF ls_header-order_status = gc_status_cancelled
        OR ls_header-order_status = gc_status_completed.
          zcx_sales_error=>raise_msg(
            iv_msgno = '027'
            iv_msgv1 = iv_order_id
            iv_msgv2 = ls_header-order_status ).
        ENDIF.

        IF iv_new_status IS NOT INITIAL.
          IF iv_new_status = gc_status_cancelled.
            unlock_order( iv_order_id ).
            cancel_order( iv_order_id = iv_order_id iv_commit = iv_commit ).
            RETURN.
          ENDIF.

          IF iv_new_status <> gc_status_new
          AND iv_new_status <> gc_status_confirmed
          AND iv_new_status <> gc_status_completed.
            zcx_sales_error=>raise_msg(
              iv_msgno = '032'
              iv_msgv1 = ls_header-order_status
              iv_msgv2 = iv_new_status ).
          ENDIF.
          ls_header-order_status = iv_new_status.
        ENDIF.

        IF iv_new_date IS NOT INITIAL.
          ls_header-order_date = iv_new_date.
        ENDIF.

        UPDATE zsales_order
          SET order_date   = @ls_header-order_date,
              order_status = @ls_header-order_status
          WHERE order_id = @iv_order_id.

        IF sy-subrc <> 0.
          zcx_sales_error=>raise_msg( iv_msgno = '031' iv_msgv1 = 'UPDATE ZSALES_ORDER' ).
        ENDIF.

        IF iv_commit = abap_true.
          COMMIT WORK AND WAIT.
        ENDIF.
      CLEANUP.
        unlock_order( iv_order_id ).
    ENDTRY.
    unlock_order( iv_order_id ).
  ENDMETHOD.

  METHOD cancel_order.
    lock_order( iv_order_id ).
    TRY.
        get_order( EXPORTING iv_order_id = iv_order_id
                   IMPORTING es_header   = DATA(ls_header)
                             et_items    = DATA(lt_items) ).

        IF ls_header-order_status = gc_status_cancelled.
          zcx_sales_error=>raise_msg( iv_msgno = '026' iv_msgv1 = iv_order_id ).
        ENDIF.

        IF ls_header-order_status = gc_status_completed.
          zcx_sales_error=>raise_msg(
            iv_msgno = '027'
            iv_msgv1 = iv_order_id
            iv_msgv2 = ls_header-order_status ).
        ENDIF.

        LOOP AT lt_items INTO DATA(ls_item).
          mo_prod_svc->adjust_stock(
            iv_product_id = ls_item-product_id
            iv_delta_qty  = ls_item-quantity
            iv_commit     = abap_false ).
        ENDLOOP.

        UPDATE zsales_order
          SET order_status = @gc_status_cancelled
          WHERE order_id = @iv_order_id.

        IF sy-subrc <> 0.
          zcx_sales_error=>raise_msg( iv_msgno = '031' iv_msgv1 = 'CANCEL ZSALES_ORDER' ).
        ENDIF.

        IF iv_commit = abap_true.
          COMMIT WORK AND WAIT.
        ENDIF.
      CATCH zcx_sales_error INTO DATA(lo_ex).
        ROLLBACK WORK.
        unlock_order( iv_order_id ).
        RAISE EXCEPTION lo_ex.
      CLEANUP.
        unlock_order( iv_order_id ).
    ENDTRY.
    unlock_order( iv_order_id ).
  ENDMETHOD.

  METHOD get_next_order_id.
    CALL FUNCTION 'NUMBER_GET_NEXT'
      EXPORTING
        nr_range_nr             = '01'
        object                  = 'ZSO_ID'
      IMPORTING
        number                  = rv_order_id
      EXCEPTIONS
        interval_not_found      = 1
        number_range_not_intern = 2
        object_not_found        = 3
        quantity_is_0           = 4
        quantity_is_not_1       = 5
        interval_overflow       = 6
        buffer_overflow         = 7
        OTHERS                  = 8.

    IF sy-subrc <> 0.
      zcx_sales_error=>raise_msg( iv_msgno = '030' iv_msgv1 = sy-subrc ).
    ENDIF.
  ENDMETHOD.

  METHOD lock_order.
    CALL FUNCTION 'ENQUEUE_EZ_SALES_ORDER'
      EXPORTING
        mode_zsales_order = 'E'
        client            = sy-mandt
        order_id          = iv_order_id
      EXCEPTIONS
        foreign_lock      = 1
        system_failure    = 2
        OTHERS            = 3.
    IF sy-subrc <> 0.
      zcx_sales_error=>raise_msg(
        iv_msgno = '029'
        iv_msgv1 = 'Sales Order'
        iv_msgv2 = iv_order_id ).
    ENDIF.
  ENDMETHOD.

  METHOD unlock_order.
    CALL FUNCTION 'DEQUEUE_EZ_SALES_ORDER'
      EXPORTING
        mode_zsales_order = 'E'
        client            = sy-mandt
        order_id          = iv_order_id.
  ENDMETHOD.

ENDCLASS.
