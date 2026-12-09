*"* use this source file for your ABAP unit test classes
CLASS ltc_sales_order_tests DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA mo_cust_svc  TYPE REF TO zcl_customer_service.
    DATA mo_prod_svc  TYPE REF TO zcl_product_service.
    DATA mo_order_svc TYPE REF TO zcl_sales_order_service.
    DATA mo_rpt_svc   TYPE REF TO zcl_sales_report.

    METHODS setup RAISING zcx_sales_error.
    METHODS teardown.

    METHODS test_create_customer        FOR TESTING RAISING cx_static_check.
    METHODS test_create_product         FOR TESTING RAISING cx_static_check.
    METHODS test_create_single_order    FOR TESTING RAISING cx_static_check.
    METHODS test_create_multi_item_ord  FOR TESTING RAISING cx_static_check.
    METHODS test_insufficient_stock     FOR TESTING RAISING cx_static_check.
    METHODS test_invalid_customer       FOR TESTING RAISING cx_static_check.
    METHODS test_invalid_product        FOR TESTING RAISING cx_static_check.
    METHODS test_cancel_restores_stock  FOR TESTING RAISING cx_static_check.
    METHODS test_double_cancel_blocked  FOR TESTING RAISING cx_static_check.
    METHODS test_sales_report           FOR TESTING RAISING cx_static_check.
ENDCLASS.

CLASS ltc_sales_order_tests IMPLEMENTATION.

  METHOD setup.
    mo_cust_svc  = NEW zcl_customer_service( ).
    mo_prod_svc  = NEW zcl_product_service( ).
    mo_order_svc = NEW zcl_sales_order_service(
      io_customer_svc = mo_cust_svc
      io_product_svc  = mo_prod_svc ).
    mo_rpt_svc   = NEW zcl_sales_report( ).

    mo_cust_svc->create_customer(
      is_customer = VALUE #(
        customer_id   = 'UTCUST01'
        customer_name = 'Unit Test Corp'
        city          = 'Berlin' )
      iv_commit   = abap_false ).

    mo_prod_svc->create_product(
      is_product = VALUE #(
        product_id     = 'UTPROD01'
        product_name   = 'Unit Test Laptop'
        unit_price     = '1000.00'
        currency       = 'USD'
        stock_quantity = 10
        unit           = 'EA' )
      iv_commit  = abap_false ).

    mo_prod_svc->create_product(
      is_product = VALUE #(
        product_id     = 'UTPROD02'
        product_name   = 'Unit Test Mouse'
        unit_price     = '50.00'
        currency       = 'USD'
        stock_quantity = 20
        unit           = 'EA' )
      iv_commit  = abap_false ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD test_create_customer.
    DATA(ls_cust) = mo_cust_svc->create_customer(
      is_customer = VALUE #(
        customer_id   = 'UTCUST02'
        customer_name = 'Alpha GmbH' )
      iv_commit   = abap_false ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_cust-customer_id
      exp = 'UTCUST02' ).
  ENDMETHOD.

  METHOD test_create_product.
    DATA(ls_prod) = mo_prod_svc->create_product(
      is_product = VALUE #(
        product_id     = 'UTPROD03'
        product_name   = 'Keyboard'
        unit_price     = '80.00'
        stock_quantity = 15 )
      iv_commit  = abap_false ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_prod-unit_price
      exp = CONV zde_price( '80.00' ) ).
  ENDMETHOD.

  METHOD test_create_single_order.
    mo_order_svc->create_order(
      EXPORTING
        iv_customer_id = 'UTCUST01'
        it_items       = VALUE #( ( product_id = 'UTPROD01' quantity = 2 ) )
        iv_commit      = abap_false
      IMPORTING
        es_header      = DATA(ls_hdr)
        et_items       = DATA(lt_itm) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_hdr-total_amount
      exp = CONV zde_total_amt( '2000.00' ) ).
    cl_abap_unit_assert=>assert_equals(
      act = lines( lt_itm )
      exp = 1 ).

    DATA(ls_prod) = mo_prod_svc->get_product( 'UTPROD01' ).
    cl_abap_unit_assert=>assert_equals(
      act = ls_prod-stock_quantity
      exp = CONV zde_stock_qty( 8 ) ).
  ENDMETHOD.

  METHOD test_create_multi_item_ord.
    mo_order_svc->create_order(
      EXPORTING
        iv_customer_id = 'UTCUST01'
        it_items       = VALUE #(
          ( product_id = 'UTPROD01' quantity = 1 )
          ( product_id = 'UTPROD02' quantity = 4 ) )
        iv_commit      = abap_false
      IMPORTING
        es_header      = DATA(ls_hdr)
        et_items       = DATA(lt_itm) ).

    cl_abap_unit_assert=>assert_equals(
      act = ls_hdr-total_amount
      exp = CONV zde_total_amt( '1200.00' ) ).
    cl_abap_unit_assert=>assert_equals(
      act = lines( lt_itm )
      exp = 2 ).
  ENDMETHOD.

  METHOD test_insufficient_stock.
    TRY.
        mo_order_svc->create_order(
          EXPORTING
            iv_customer_id = 'UTCUST01'
            it_items       = VALUE #( ( product_id = 'UTPROD01' quantity = 999 ) )
            iv_commit      = abap_false ).
        cl_abap_unit_assert=>fail( 'Expected insufficient stock exception' ).
      CATCH zcx_sales_error INTO DATA(lo_ex).
        cl_abap_unit_assert=>assert_equals(
          act = lo_ex->if_t100_message~t100key-msgno
          exp = '015' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_invalid_customer.
    TRY.
        mo_order_svc->create_order(
          EXPORTING
            iv_customer_id = 'NO_SUCH_ID'
            it_items       = VALUE #( ( product_id = 'UTPROD01' quantity = 1 ) )
            iv_commit      = abap_false ).
        cl_abap_unit_assert=>fail( 'Expected invalid customer exception' ).
      CATCH zcx_sales_error INTO DATA(lo_ex).
        cl_abap_unit_assert=>assert_equals(
          act = lo_ex->if_t100_message~t100key-msgno
          exp = '001' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_invalid_product.
    TRY.
        mo_order_svc->create_order(
          EXPORTING
            iv_customer_id = 'UTCUST01'
            it_items       = VALUE #( ( product_id = 'NO_SUCH_PR' quantity = 1 ) )
            iv_commit      = abap_false ).
        cl_abap_unit_assert=>fail( 'Expected invalid product exception' ).
      CATCH zcx_sales_error INTO DATA(lo_ex).
        cl_abap_unit_assert=>assert_equals(
          act = lo_ex->if_t100_message~t100key-msgno
          exp = '010' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_cancel_restores_stock.
    mo_order_svc->create_order(
      EXPORTING
        iv_customer_id = 'UTCUST01'
        it_items       = VALUE #( ( product_id = 'UTPROD01' quantity = 3 ) )
        iv_commit      = abap_false
      IMPORTING
        es_header      = DATA(ls_hdr) ).

    mo_order_svc->cancel_order(
      iv_order_id = ls_hdr-order_id
      iv_commit   = abap_false ).

    DATA(ls_prod) = mo_prod_svc->get_product( 'UTPROD01' ).
    cl_abap_unit_assert=>assert_equals(
      act = ls_prod-stock_quantity
      exp = CONV zde_stock_qty( 10 ) ).
  ENDMETHOD.

  METHOD test_double_cancel_blocked.
    mo_order_svc->create_order(
      EXPORTING
        iv_customer_id = 'UTCUST01'
        it_items       = VALUE #( ( product_id = 'UTPROD01' quantity = 1 ) )
        iv_commit      = abap_false
      IMPORTING
        es_header      = DATA(ls_hdr) ).

    mo_order_svc->cancel_order(
      iv_order_id = ls_hdr-order_id
      iv_commit   = abap_false ).

    TRY.
        mo_order_svc->cancel_order(
          iv_order_id = ls_hdr-order_id
          iv_commit   = abap_false ).
        cl_abap_unit_assert=>fail( 'Expected double-cancel exception' ).
      CATCH zcx_sales_error INTO DATA(lo_ex).
        cl_abap_unit_assert=>assert_equals(
          act = lo_ex->if_t100_message~t100key-msgno
          exp = '026' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_sales_report.
    mo_order_svc->create_order(
      EXPORTING
        iv_customer_id = 'UTCUST01'
        it_items       = VALUE #( ( product_id = 'UTPROD02' quantity = 2 ) )
        iv_commit      = abap_false ).

    DATA(lt_cust_sales) = mo_rpt_svc->get_customer_sales(
      it_cust_range = VALUE #( ( sign = 'I' option = 'EQ' low = 'UTCUST01' ) ) ).

    cl_abap_unit_assert=>assert_not_initial( lt_cust_sales ).
  ENDMETHOD.

ENDCLASS.
