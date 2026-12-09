CLASS zcx_sales_error DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_t100_message.

    DATA mv_msgv1 TYPE symsgv READ-ONLY.
    DATA mv_msgv2 TYPE symsgv READ-ONLY.
    DATA mv_msgv3 TYPE symsgv READ-ONLY.
    DATA mv_msgv4 TYPE symsgv READ-ONLY.

    METHODS constructor
      IMPORTING
        !textid   LIKE if_t100_message=>t100key OPTIONAL
        !previous LIKE previous OPTIONAL
        !mv_msgv1 TYPE symsgv OPTIONAL
        !mv_msgv2 TYPE symsgv OPTIONAL
        !mv_msgv3 TYPE symsgv OPTIONAL
        !mv_msgv4 TYPE symsgv OPTIONAL.

    CLASS-METHODS raise_msg
      IMPORTING
        !iv_msgid TYPE symsgid DEFAULT 'ZMSG_SALES'
        !iv_msgno TYPE symsgno
        !iv_msgv1 TYPE any OPTIONAL
        !iv_msgv2 TYPE any OPTIONAL
        !iv_msgv3 TYPE any OPTIONAL
        !iv_msgv4 TYPE any OPTIONAL
      RAISING
        zcx_sales_error.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.

CLASS zcx_sales_error IMPLEMENTATION.

  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    CALL METHOD super->constructor
      EXPORTING
        previous = previous.

    me->mv_msgv1 = mv_msgv1.
    me->mv_msgv2 = mv_msgv2.
    me->mv_msgv3 = mv_msgv3.
    me->mv_msgv4 = mv_msgv4.

    CLEAR me->textid.
    IF textid IS INITIAL.
      if_t100_message~t100key = if_t100_message=>default_textid.
    ELSE.
      if_t100_message~t100key = textid.
    ENDIF.
  ENDMETHOD.

  METHOD raise_msg.
    DATA(ls_t100key) = VALUE scx_t100key(
      msgid = iv_msgid
      msgno = iv_msgno
      attr1 = COND #( WHEN iv_msgv1 IS SUPPLIED THEN 'MV_MSGV1' )
      attr2 = COND #( WHEN iv_msgv2 IS SUPPLIED THEN 'MV_MSGV2' )
      attr3 = COND #( WHEN iv_msgv3 IS SUPPLIED THEN 'MV_MSGV3' )
      attr4 = COND #( WHEN iv_msgv4 IS SUPPLIED THEN 'MV_MSGV4' )
    ).

    RAISE EXCEPTION TYPE zcx_sales_error
      EXPORTING
        textid   = ls_t100key
        mv_msgv1 = |{ iv_msgv1 }|
        mv_msgv2 = |{ iv_msgv2 }|
        mv_msgv3 = |{ iv_msgv3 }|
        mv_msgv4 = |{ iv_msgv4 }|.
  ENDMETHOD.

ENDCLASS.
