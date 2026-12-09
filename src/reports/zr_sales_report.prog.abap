REPORT zr_sales_report.

DATA: gv_cid  TYPE zde_cust_id,
      gv_pid  TYPE zde_prod_id,
      gv_date TYPE zde_order_date.

SELECTION-SCREEN BEGIN OF BLOCK b_rep WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_all  RADIOBUTTON GROUP rep DEFAULT 'X' USER-COMMAND sel,
              p_cust RADIOBUTTON GROUP rep,
              p_prod RADIOBUTTON GROUP rep,
              p_mth  RADIOBUTTON GROUP rep,
              p_top  RADIOBUTTON GROUP rep,
              p_canc RADIOBUTTON GROUP rep.
SELECTION-SCREEN END OF BLOCK b_rep.

SELECTION-SCREEN BEGIN OF BLOCK b_flt WITH FRAME TITLE TEXT-002.
  SELECT-OPTIONS: s_cid  FOR gv_cid  MODIF ID cus,
                  s_pid  FOR gv_pid  MODIF ID prd,
                  s_date FOR gv_date.
  PARAMETERS: p_topn TYPE i DEFAULT 10 MODIF ID top.
SELECTION-SCREEN END OF BLOCK b_flt.

AT SELECTION-SCREEN OUTPUT.
  LOOP AT SCREEN.
    IF screen-group1 = 'TOP' AND p_top = abap_false.
      screen-active = 0.
      MODIFY SCREEN.
    ENDIF.
  ENDLOOP.

START-OF-SELECTION.
  DATA(lo_rpt_svc) = NEW zcl_sales_report( ).

  CASE abap_true.
    WHEN p_all.
      DATA(lt_all) = lo_rpt_svc->get_all_sales_orders(
        it_cust_range = s_cid[]
        it_date_range = s_date[] ).
      PERFORM display_alv USING 'All Sales Orders' 'TOTAL_AMOUNT' '' abap_true CHANGING lt_all.

    WHEN p_cust.
      DATA(lt_cust) = lo_rpt_svc->get_customer_sales(
        it_cust_range = s_cid[]
        it_date_range = s_date[] ).
      PERFORM display_alv USING 'Customer-Wise Sales Summary' 'TOTAL_AMOUNT' '' abap_false CHANGING lt_cust.

    WHEN p_prod.
      DATA(lt_prod) = lo_rpt_svc->get_product_sales(
        it_prod_range = s_pid[]
        it_date_range = s_date[] ).
      PERFORM display_alv USING 'Product-Wise Sales Summary' 'TOTAL_AMOUNT' 'TOTAL_QTY' abap_false CHANGING lt_prod.

    WHEN p_mth.
      DATA(lt_mth) = lo_rpt_svc->get_monthly_sales( it_date_range = s_date[] ).
      PERFORM display_alv USING 'Monthly Sales Summary' 'TOTAL_AMOUNT' '' abap_false CHANGING lt_mth.

    WHEN p_top.
      DATA(lt_top) = lo_rpt_svc->get_top_selling_products(
        iv_top_n      = p_topn
        it_date_range = s_date[] ).
      PERFORM display_alv USING |Top { p_topn } Selling Products| 'TOTAL_AMOUNT' 'TOTAL_QTY' abap_false CHANGING lt_top.

    WHEN p_canc.
      DATA(lt_canc) = lo_rpt_svc->get_cancelled_orders(
        it_cust_range = s_cid[]
        it_date_range = s_date[] ).
      PERFORM display_alv USING 'Cancelled Sales Orders' 'TOTAL_AMOUNT' '' abap_true CHANGING lt_canc.
  ENDCASE.

FORM display_alv USING    iv_title       TYPE lvc_title
                          iv_amt_col     TYPE lvc_fname
                          iv_qty_col     TYPE lvc_fname
                          iv_has_icon    TYPE abap_bool
                 CHANGING ct_table       TYPE STANDARD TABLE.
  IF ct_table IS INITIAL.
    MESSAGE 'No data found for the selected criteria.' TYPE 'S' DISPLAY LIKE 'W'.
    RETURN.
  ENDIF.

  TRY.
      cl_salv_table=>factory(
        IMPORTING
          r_salv_table = DATA(lo_alv)
        CHANGING
          t_table      = ct_table ).

      lo_alv->get_functions( )->set_all( abap_true ).
      lo_alv->get_display_settings( )->set_striped_pattern( abap_true ).
      lo_alv->get_display_settings( )->set_list_header( iv_title ).

      DATA(lo_cols) = lo_alv->get_columns( ).
      lo_cols->set_optimize( abap_true ).

      IF iv_has_icon = abap_true.
        TRY.
            DATA(lo_icon_col) = CAST cl_salv_column_table( lo_cols->get_column( 'STATUS_ICON' ) ).
            lo_icon_col->set_icon( abap_true ).
            lo_icon_col->set_short_text( 'Ind.' ).
            lo_icon_col->set_medium_text( 'Status Ind.' ).
            lo_icon_col->set_long_text( 'Status Indicator' ).
          CATCH cx_salv_not_found cx_sy_move_cast_error.
        ENDTRY.
      ENDIF.

      IF iv_amt_col IS NOT INITIAL.
        TRY.
            DATA(lo_amt_col) = lo_cols->get_column( iv_amt_col ).
            lo_amt_col->set_currency_column( 'CURRENCY' ).
            lo_alv->get_aggregations( )->add_aggregation(
              columnname  = iv_amt_col
              aggregation = if_salv_c_aggregation=>total ).
          CATCH cx_salv_not_found cx_salv_data_error cx_salv_existing.
        ENDTRY.
      ENDIF.

      IF iv_qty_col IS NOT INITIAL.
        TRY.
            DATA(lo_qty_col) = lo_cols->get_column( iv_qty_col ).
            lo_qty_col->set_quantity_column( 'UNIT' ).
            lo_alv->get_aggregations( )->add_aggregation(
              columnname  = iv_qty_col
              aggregation = if_salv_c_aggregation=>total ).
          CATCH cx_salv_not_found cx_salv_data_error cx_salv_existing.
        ENDTRY.
      ENDIF.

      TRY.
          DATA(lo_cnt_col) = lo_cols->get_column( 'ORDER_COUNT' ).
          lo_cnt_col->set_short_text( 'Orders' ).
          lo_cnt_col->set_medium_text( 'Order Count' ).
          lo_cnt_col->set_long_text( 'Total Number of Orders' ).
        CATCH cx_salv_not_found.
      ENDTRY.

      TRY.
          DATA(lo_mth_col) = lo_cols->get_column( 'SALES_MONTH' ).
          lo_mth_col->set_short_text( 'Month' ).
          lo_mth_col->set_medium_text( 'Sales Month' ).
          lo_mth_col->set_long_text( 'Sales Month (YYYY-MM)' ).
        CATCH cx_salv_not_found.
      ENDTRY.

      lo_alv->display( ).
    CATCH cx_salv_msg INTO DATA(lo_ex).
      MESSAGE lo_ex TYPE 'S' DISPLAY LIKE 'E'.
  ENDTRY.
ENDFORM.
