REPORT zr_product_management.

SELECTION-SCREEN BEGIN OF BLOCK b_mode WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_add  RADIOBUTTON GROUP grp1 DEFAULT 'X' USER-COMMAND mode,
              p_prc  RADIOBUTTON GROUP grp1,
              p_stk  RADIOBUTTON GROUP grp1,
              p_disp RADIOBUTTON GROUP grp1.
SELECTION-SCREEN END OF BLOCK b_mode.

SELECTION-SCREEN BEGIN OF BLOCK b_data WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_pid   TYPE zde_prod_id,
              p_pname TYPE zde_prod_name MODIF ID add,
              p_desc  TYPE zde_prod_desc MODIF ID add,
              p_price TYPE zde_price     MODIF ID prc,
              p_curr  TYPE waers         DEFAULT 'USD' MODIF ID prc,
              p_qty   TYPE zde_stock_qty MODIF ID stk,
              p_unit  TYPE meins         DEFAULT 'EA'  MODIF ID add.
SELECTION-SCREEN END OF BLOCK b_data.

AT SELECTION-SCREEN OUTPUT.
  LOOP AT SCREEN.
    CASE abap_true.
      WHEN p_prc.
        IF screen-group1 = 'ADD' OR screen-group1 = 'STK'.
          screen-active = 0.
          MODIFY SCREEN.
        ENDIF.
      WHEN p_stk.
        IF screen-group1 = 'ADD' OR screen-group1 = 'PRC'.
          screen-active = 0.
          MODIFY SCREEN.
        ENDIF.
      WHEN p_disp.
        IF screen-group1 = 'PRC' OR screen-group1 = 'STK' OR screen-name = 'P_DESC' OR screen-name = 'P_UNIT'.
          screen-active = 0.
          MODIFY SCREEN.
        ENDIF.
    ENDCASE.
  ENDLOOP.

START-OF-SELECTION.
  DATA(lo_prod_svc) = NEW zcl_product_service( ).

  TRY.
      CASE abap_true.
        WHEN p_add.
          DATA(ls_prod) = VALUE zproduct(
            product_id     = p_pid
            product_name   = p_pname
            description    = p_desc
            unit_price     = p_price
            currency       = p_curr
            stock_quantity = p_qty
            unit           = p_unit ).
          lo_prod_svc->create_product( ls_prod ).
          MESSAGE s012(zmsg_sales) WITH p_pid.

        WHEN p_prc.
          lo_prod_svc->update_price(
            iv_product_id = p_pid
            iv_new_price  = p_price
            iv_currency   = p_curr ).
          MESSAGE s012(zmsg_sales) WITH p_pid.

        WHEN p_stk.
          lo_prod_svc->adjust_stock(
            iv_product_id = p_pid
            iv_delta_qty  = p_qty ).
          MESSAGE s012(zmsg_sales) WITH p_pid.

        WHEN p_disp.
          DATA(lt_products) = lo_prod_svc->search_products(
            iv_product_id = p_pid
            iv_name       = p_pname ).

          IF lt_products IS INITIAL.
            MESSAGE 'No matching products found.' TYPE 'S' DISPLAY LIKE 'W'.
            RETURN.
          ENDIF.

          TRY.
              cl_salv_table=>factory(
                IMPORTING
                  r_salv_table = DATA(lo_alv)
                CHANGING
                  t_table      = lt_products ).
              lo_alv->get_functions( )->set_all( abap_true ).
              lo_alv->get_columns( )->set_optimize( abap_true ).
              lo_alv->get_display_settings( )->set_striped_pattern( abap_true ).
              lo_alv->display( ).
            CATCH cx_salv_msg INTO DATA(lo_salv_ex).
              MESSAGE lo_salv_ex TYPE 'S' DISPLAY LIKE 'E'.
          ENDTRY.
      ENDCASE.

    CATCH zcx_sales_error INTO DATA(lo_ex).
      MESSAGE lo_ex TYPE 'S' DISPLAY LIKE 'E'.
  ENDTRY.
