CLASS zcl_customer_service DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES tt_customers TYPE STANDARD TABLE OF zcustomer WITH DEFAULT KEY.

    METHODS create_customer
      IMPORTING
        !is_customer       TYPE zcustomer
        !iv_commit         TYPE abap_bool DEFAULT abap_true
      RETURNING
        VALUE(rs_customer) TYPE zcustomer
      RAISING
        zcx_sales_error.

    METHODS update_customer
      IMPORTING
        !is_customer       TYPE zcustomer
        !iv_commit         TYPE abap_bool DEFAULT abap_true
      RETURNING
        VALUE(rs_customer) TYPE zcustomer
      RAISING
        zcx_sales_error.

    METHODS get_customer
      IMPORTING
        !iv_customer_id    TYPE zde_cust_id
      RETURNING
        VALUE(rs_customer) TYPE zcustomer
      RAISING
        zcx_sales_error.

    METHODS search_customers
      IMPORTING
        !iv_customer_id     TYPE zde_cust_id OPTIONAL
        !iv_name            TYPE zde_cust_name OPTIONAL
      RETURNING
        VALUE(rt_customers) TYPE tt_customers.

    METHODS customer_exists
      IMPORTING
        !iv_customer_id  TYPE zde_cust_id
      RETURNING
        VALUE(rv_exists) TYPE abap_bool.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.

CLASS zcl_customer_service IMPLEMENTATION.

  METHOD create_customer.
    IF is_customer-customer_id IS INITIAL.
      zcx_sales_error=>raise_msg( iv_msgno = '001' iv_msgv1 = '<BLANK>' ).
    ENDIF.

    IF is_customer-customer_name IS INITIAL.
      zcx_sales_error=>raise_msg( iv_msgno = '004' ).
    ENDIF.

    IF customer_exists( is_customer-customer_id ) = abap_true.
      zcx_sales_error=>raise_msg( iv_msgno = '002' iv_msgv1 = is_customer-customer_id ).
    ENDIF.

    rs_customer            = is_customer.
    rs_customer-client     = sy-mandt.
    rs_customer-created_on = COND #( WHEN is_customer-created_on IS INITIAL
                                     THEN sy-datum
                                     ELSE is_customer-created_on ).

    INSERT zcustomer FROM @rs_customer.
    IF sy-subrc <> 0.
      zcx_sales_error=>raise_msg( iv_msgno = '031' iv_msgv1 = 'INSERT ZCUSTOMER' ).
    ENDIF.

    IF iv_commit = abap_true.
      COMMIT WORK AND WAIT.
    ENDIF.
  ENDMETHOD.

  METHOD update_customer.
    IF is_customer-customer_name IS INITIAL.
      zcx_sales_error=>raise_msg( iv_msgno = '004' ).
    ENDIF.

    DATA(ls_existing) = get_customer( is_customer-customer_id ).

    rs_customer            = is_customer.
    rs_customer-client     = sy-mandt.
    rs_customer-created_on = ls_existing-created_on.

    UPDATE zcustomer FROM @rs_customer.
    IF sy-subrc <> 0.
      zcx_sales_error=>raise_msg( iv_msgno = '031' iv_msgv1 = 'UPDATE ZCUSTOMER' ).
    ENDIF.

    IF iv_commit = abap_true.
      COMMIT WORK AND WAIT.
    ENDIF.
  ENDMETHOD.

  METHOD get_customer.
    SELECT SINGLE *
      FROM zcustomer
      WHERE customer_id = @iv_customer_id
      INTO @rs_customer.

    IF sy-subrc <> 0.
      zcx_sales_error=>raise_msg( iv_msgno = '001' iv_msgv1 = iv_customer_id ).
    ENDIF.
  ENDMETHOD.

  METHOD search_customers.
    IF iv_customer_id IS NOT INITIAL.
      SELECT *
        FROM zcustomer
        WHERE customer_id = @iv_customer_id
        INTO TABLE @rt_customers.
    ELSE.
      SELECT *
        FROM zcustomer
        ORDER BY customer_id
        INTO TABLE @rt_customers.
    ENDIF.

    IF iv_name IS NOT INITIAL.
      DELETE rt_customers WHERE NOT ( customer_name CS iv_name ).
    ENDIF.
  ENDMETHOD.

  METHOD customer_exists.
    SELECT SINGLE @abap_true
      FROM zcustomer
      WHERE customer_id = @iv_customer_id
      INTO @rv_exists.
  ENDMETHOD.

ENDCLASS.
