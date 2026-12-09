REPORT zr_customer_management.

SELECTION-SCREEN BEGIN OF BLOCK b_mode WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_add  RADIOBUTTON GROUP grp1 DEFAULT 'X' USER-COMMAND mode,
              p_upd  RADIOBUTTON GROUP grp1,
              p_disp RADIOBUTTON GROUP grp1.
SELECTION-SCREEN END OF BLOCK b_mode.

SELECTION-SCREEN BEGIN OF BLOCK b_data WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_cid   TYPE zde_cust_id,
              p_cname TYPE zde_cust_name,
              p_email TYPE zde_email   MODIF ID det,
              p_phone TYPE zde_phone   MODIF ID det,
              p_addr  TYPE zde_address MODIF ID det,
              p_city  TYPE zde_city    MODIF ID det.
SELECTION-SCREEN END OF BLOCK b_data.

AT SELECTION-SCREEN OUTPUT.
  LOOP AT SCREEN.
    IF screen-group1 = 'DET' AND p_disp = abap_true.
      screen-active = 0.
      MODIFY SCREEN.
    ENDIF.
  ENDLOOP.

START-OF-SELECTION.
  DATA(lo_cust_svc) = NEW zcl_customer_service( ).

  TRY.
      CASE abap_true.
        WHEN p_add.
          DATA(ls_new_cust) = VALUE zcustomer(
            customer_id   = p_cid
            customer_name = p_cname
            email         = p_email
            phone         = p_phone
            address       = p_addr
            city          = p_city ).
          lo_cust_svc->create_customer( ls_new_cust ).
          MESSAGE s003(zmsg_sales) WITH p_cid.

        WHEN p_upd.
          DATA(ls_upd_cust) = VALUE zcustomer(
            customer_id   = p_cid
            customer_name = p_cname
            email         = p_email
            phone         = p_phone
            address       = p_addr
            city          = p_city ).
          lo_cust_svc->update_customer( ls_upd_cust ).
          MESSAGE s003(zmsg_sales) WITH p_cid.

        WHEN p_disp.
          DATA(lt_customers) = lo_cust_svc->search_customers(
            iv_customer_id = p_cid
            iv_name        = p_cname ).

          IF lt_customers IS INITIAL.
            MESSAGE 'No matching customers found.' TYPE 'S' DISPLAY LIKE 'W'.
            RETURN.
          ENDIF.

          TRY.
              cl_salv_table=>factory(
                IMPORTING
                  r_salv_table = DATA(lo_alv)
                CHANGING
                  t_table      = lt_customers ).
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
