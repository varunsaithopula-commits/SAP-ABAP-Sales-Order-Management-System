REPORT zr_display_sales_order.

DATA: gv_oid  TYPE zde_order_id,
      gv_cid  TYPE zde_cust_id,
      gv_date TYPE zde_order_date.

SELECTION-SCREEN BEGIN OF BLOCK b_mode WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_disp RADIOBUTTON GROUP grp1 DEFAULT 'X' USER-COMMAND mode,
              p_conf RADIOBUTTON GROUP grp1,
              p_comp RADIOBUTTON GROUP grp1,
              p_canc RADIOBUTTON GROUP grp1,
              p_updt RADIOBUTTON GROUP grp1.
SELECTION-SCREEN END OF BLOCK b_mode.

SELECTION-SCREEN BEGIN OF BLOCK b_srch WITH FRAME TITLE TEXT-002.
  SELECT-OPTIONS: s_oid  FOR gv_oid  MODIF ID src,
                  s_cid  FOR gv_cid  MODIF ID src,
                  s_date FOR gv_date MODIF ID src.
SELECTION-SCREEN END OF BLOCK b_srch.

SELECTION-SCREEN BEGIN OF BLOCK b_act WITH FRAME TITLE TEXT-003.
  PARAMETERS: p_act_id TYPE zde_order_id   MODIF ID act,
              p_new_dt TYPE zde_order_date MODIF ID upd.
SELECTION-SCREEN END OF BLOCK b_act.

CLASS lcl_event_handler DEFINITION.
  PUBLIC SECTION.
    METHODS constructor
      IMPORTING
        !it_orders    TYPE zcl_sales_order_service=>tt_sales_orders
        !io_order_svc TYPE REF TO zcl_sales_order_service.

    METHODS on_double_click
      FOR EVENT double_click OF cl_salv_events_table
      IMPORTING
        !row
        !column.
  PRIVATE SECTION.
    DATA mt_orders    TYPE zcl_sales_order_service=>tt_sales_orders.
    DATA mo_order_svc TYPE REF TO zcl_sales_order_service.
ENDCLASS.

CLASS lcl_event_handler IMPLEMENTATION.
  METHOD constructor.
    mt_orders    = it_orders.
    mo_order_svc = io_order_svc.
  ENDMETHOD.

  METHOD on_double_click.
    READ TABLE mt_orders INDEX row INTO DATA(ls_order).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    TRY.
        mo_order_svc->get_order(
          EXPORTING iv_order_id = ls_order-order_id
          IMPORTING et_items    = DATA(lt_items) ).

        cl_salv_table=>factory(
          IMPORTING
            r_salv_table = DATA(lo_item_alv)
          CHANGING
            t_table      = lt_items ).
        lo_item_alv->get_columns( )->set_optimize( abap_true ).
        lo_item_alv->get_display_settings( )->set_list_header(
          |Items for Order { ls_order-order_id }| ).
        lo_item_alv->set_screen_popup(
          start_column = 10
          end_column   = 110
          start_line   = 5
          end_line     = 20 ).
        lo_item_alv->display( ).
      CATCH zcx_sales_error cx_salv_msg INTO DATA(lo_ex).
        MESSAGE lo_ex TYPE 'S' DISPLAY LIKE 'E'.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

AT SELECTION-SCREEN OUTPUT.
  LOOP AT SCREEN.
    IF p_disp = abap_true.
      IF screen-group1 = 'ACT' OR screen-group1 = 'UPD'.
        screen-active = 0.
        MODIFY SCREEN.
      ENDIF.
    ELSE.
      IF screen-group1 = 'SRC'.
        screen-active = 0.
        MODIFY SCREEN.
      ENDIF.
      IF screen-group1 = 'UPD' AND p_updt = abap_false.
        screen-active = 0.
        MODIFY SCREEN.
      ENDIF.
    ENDIF.
  ENDLOOP.

START-OF-SELECTION.
  DATA(lo_order_svc) = NEW zcl_sales_order_service( ).

  TRY.
      CASE abap_true.
        WHEN p_disp.
          DATA(lt_orders) = lo_order_svc->search_orders(
            it_order_id_range = s_oid[]
            it_cust_id_range  = s_cid[]
            it_date_range     = s_date[] ).

          IF lt_orders IS INITIAL.
            MESSAGE 'No matching sales orders found.' TYPE 'S' DISPLAY LIKE 'W'.
            RETURN.
          ENDIF.

          TRY.
              cl_salv_table=>factory(
                IMPORTING
                  r_salv_table = DATA(lo_alv)
                CHANGING
                  t_table      = lt_orders ).
              lo_alv->get_functions( )->set_all( abap_true ).
              lo_alv->get_columns( )->set_optimize( abap_true ).
              lo_alv->get_display_settings( )->set_striped_pattern( abap_true ).
              lo_alv->get_display_settings( )->set_list_header(
                'Sales Orders (Double-click a row to view items)' ).

              DATA(lo_handler) = NEW lcl_event_handler(
                it_orders    = lt_orders
                io_order_svc = lo_order_svc ).
              DATA(lo_events) = lo_alv->get_event( ).
              SET HANDLER lo_handler->on_double_click FOR lo_events.

              lo_alv->display( ).
            CATCH cx_salv_msg INTO DATA(lo_salv_ex).
              MESSAGE lo_salv_ex TYPE 'S' DISPLAY LIKE 'E'.
          ENDTRY.

        WHEN p_conf.
          lo_order_svc->update_order(
            iv_order_id   = p_act_id
            iv_new_status = zcl_sales_order_service=>gc_status_confirmed ).
          MESSAGE s022(zmsg_sales) WITH p_act_id.

        WHEN p_comp.
          lo_order_svc->update_order(
            iv_order_id   = p_act_id
            iv_new_status = zcl_sales_order_service=>gc_status_completed ).
          MESSAGE s022(zmsg_sales) WITH p_act_id.

        WHEN p_canc.
          lo_order_svc->cancel_order( p_act_id ).
          MESSAGE s023(zmsg_sales) WITH p_act_id.

        WHEN p_updt.
          lo_order_svc->update_order(
            iv_order_id = p_act_id
            iv_new_date = p_new_dt ).
          MESSAGE s022(zmsg_sales) WITH p_act_id.
      ENDCASE.

    CATCH zcx_sales_error INTO DATA(lo_ex).
      MESSAGE lo_ex TYPE 'S' DISPLAY LIKE 'E'.
  ENDTRY.
