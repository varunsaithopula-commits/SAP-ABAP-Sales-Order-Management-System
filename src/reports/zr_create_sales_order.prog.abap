REPORT zr_create_sales_order.

SELECTION-SCREEN BEGIN OF BLOCK b_hdr WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_cid  TYPE zde_cust_id OBLIGATORY,
              p_date TYPE zde_order_date DEFAULT sy-datum OBLIGATORY.
SELECTION-SCREEN END OF BLOCK b_hdr.

SELECTION-SCREEN BEGIN OF BLOCK b_itm WITH FRAME TITLE TEXT-002.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(14) TEXT-010 FOR FIELD p_pid1.
    PARAMETERS p_pid1 TYPE zde_prod_id.
    SELECTION-SCREEN COMMENT 30(10) TEXT-011 FOR FIELD p_qty1.
    PARAMETERS p_qty1 TYPE zde_order_qty.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(14) TEXT-010 FOR FIELD p_pid2.
    PARAMETERS p_pid2 TYPE zde_prod_id.
    SELECTION-SCREEN COMMENT 30(10) TEXT-011 FOR FIELD p_qty2.
    PARAMETERS p_qty2 TYPE zde_order_qty.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(14) TEXT-010 FOR FIELD p_pid3.
    PARAMETERS p_pid3 TYPE zde_prod_id.
    SELECTION-SCREEN COMMENT 30(10) TEXT-011 FOR FIELD p_qty3.
    PARAMETERS p_qty3 TYPE zde_order_qty.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(14) TEXT-010 FOR FIELD p_pid4.
    PARAMETERS p_pid4 TYPE zde_prod_id.
    SELECTION-SCREEN COMMENT 30(10) TEXT-011 FOR FIELD p_qty4.
    PARAMETERS p_qty4 TYPE zde_order_qty.
  SELECTION-SCREEN END OF LINE.

  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(14) TEXT-010 FOR FIELD p_pid5.
    PARAMETERS p_pid5 TYPE zde_prod_id.
    SELECTION-SCREEN COMMENT 30(10) TEXT-011 FOR FIELD p_qty5.
    PARAMETERS p_qty5 TYPE zde_order_qty.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK b_itm.

START-OF-SELECTION.
  DATA(lt_items) = VALUE zcl_sales_order_service=>tt_order_item_input( ).

  IF p_pid1 IS NOT INITIAL OR p_qty1 IS NOT INITIAL.
    APPEND VALUE #( product_id = p_pid1 quantity = p_qty1 ) TO lt_items.
  ENDIF.
  IF p_pid2 IS NOT INITIAL OR p_qty2 IS NOT INITIAL.
    APPEND VALUE #( product_id = p_pid2 quantity = p_qty2 ) TO lt_items.
  ENDIF.
  IF p_pid3 IS NOT INITIAL OR p_qty3 IS NOT INITIAL.
    APPEND VALUE #( product_id = p_pid3 quantity = p_qty3 ) TO lt_items.
  ENDIF.
  IF p_pid4 IS NOT INITIAL OR p_qty4 IS NOT INITIAL.
    APPEND VALUE #( product_id = p_pid4 quantity = p_qty4 ) TO lt_items.
  ENDIF.
  IF p_pid5 IS NOT INITIAL OR p_qty5 IS NOT INITIAL.
    APPEND VALUE #( product_id = p_pid5 quantity = p_qty5 ) TO lt_items.
  ENDIF.

  DATA(lo_order_svc) = NEW zcl_sales_order_service( ).

  TRY.
      lo_order_svc->create_order(
        EXPORTING
          iv_customer_id = p_cid
          iv_order_date  = p_date
          it_items       = lt_items
        IMPORTING
          es_header      = DATA(ls_header)
          et_items       = DATA(lt_created_items) ).

      MESSAGE s021(zmsg_sales) WITH ls_header-order_id.

      TRY.
          cl_salv_table=>factory(
            IMPORTING
              r_salv_table = DATA(lo_alv)
            CHANGING
              t_table      = lt_created_items ).
          lo_alv->get_functions( )->set_all( abap_true ).
          lo_alv->get_columns( )->set_optimize( abap_true ).
          lo_alv->get_display_settings( )->set_list_header(
            |Order { ls_header-order_id } | &
            |Customer: { ls_header-customer_id } | &
            |Total: { ls_header-total_amount } { ls_header-currency }| ).
          lo_alv->display( ).
        CATCH cx_salv_msg INTO DATA(lo_salv_ex).
          MESSAGE lo_salv_ex TYPE 'S' DISPLAY LIKE 'E'.
      ENDTRY.

    CATCH zcx_sales_error INTO DATA(lo_ex).
      MESSAGE lo_ex TYPE 'S' DISPLAY LIKE 'E'.
  ENDTRY.
