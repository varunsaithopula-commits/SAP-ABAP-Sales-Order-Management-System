REPORT zr_load_sample_data.

START-OF-SELECTION.
  DATA(lo_cust) = NEW zcl_customer_service( ).
  DATA(lo_prod) = NEW zcl_product_service( ).
  DATA(lo_ord)  = NEW zcl_sales_order_service( ).

  TRY.
      IF lo_cust->customer_exists( 'CUST000001' ) = abap_false.
        lo_cust->create_customer( VALUE #(
          customer_id = 'CUST000001' customer_name = 'Acme Corporation'
          email = 'orders@acme.com' phone = '+1-555-0101'
          address = '100 Main St' city = 'New York' ) ).
      ENDIF.
      IF lo_cust->customer_exists( 'CUST000002' ) = abap_false.
        lo_cust->create_customer( VALUE #(
          customer_id = 'CUST000002' customer_name = 'Global Tech Ltd'
          email = 'buy@globaltech.io' phone = '+44-20-7946-0102'
          address = '42 Tech Park' city = 'London' ) ).
      ENDIF.

      IF lo_prod->product_exists( 'PROD000001' ) = abap_false.
        lo_prod->create_product( VALUE #(
          product_id = 'PROD000001' product_name = 'Laptop Pro 15'
          description = '15-inch Business Laptop' unit_price = '1200.00'
          currency = 'USD' stock_quantity = 50 unit = 'EA' ) ).
      ENDIF.
      IF lo_prod->product_exists( 'PROD000002' ) = abap_false.
        lo_prod->create_product( VALUE #(
          product_id = 'PROD000002' product_name = 'Wireless Mouse'
          description = 'Ergonomic Bluetooth Mouse' unit_price = '35.00'
          currency = 'USD' stock_quantity = 200 unit = 'EA' ) ).
      ENDIF.
      IF lo_prod->product_exists( 'PROD000003' ) = abap_false.
        lo_prod->create_product( VALUE #(
          product_id = 'PROD000003' product_name = 'USB-C Dock'
          description = '10-in-1 Docking Station' unit_price = '150.00'
          currency = 'USD' stock_quantity = 75 unit = 'EA' ) ).
      ENDIF.

      lo_ord->create_order(
        EXPORTING
          iv_customer_id = 'CUST000001'
          it_items       = VALUE #(
            ( product_id = 'PROD000001' quantity = 2 )
            ( product_id = 'PROD000002' quantity = 5 ) )
        IMPORTING
          es_header      = DATA(ls_ord1) ).
      lo_ord->update_order(
        iv_order_id   = ls_ord1-order_id
        iv_new_status = zcl_sales_order_service=>gc_status_completed ).

      lo_ord->create_order(
        EXPORTING
          iv_customer_id = 'CUST000002'
          it_items       = VALUE #(
            ( product_id = 'PROD000003' quantity = 3 ) )
        IMPORTING
          es_header      = DATA(ls_ord2) ).
      lo_ord->cancel_order( ls_ord2-order_id ).

      WRITE: / 'Sample data loaded successfully!',
             / 'Completed Order:', ls_ord1-order_id,
             / 'Cancelled Order:', ls_ord2-order_id.
    CATCH zcx_sales_error INTO DATA(lo_ex).
      MESSAGE lo_ex TYPE 'S' DISPLAY LIKE 'E'.
  ENDTRY.
