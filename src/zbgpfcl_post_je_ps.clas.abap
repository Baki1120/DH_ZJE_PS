CLASS zbgpfcl_post_je_ps DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_serializable_object.
    INTERFACES if_bgmc_operation.
    INTERFACES if_bgmc_op_single_tx_uncontr.
    INTERFACES if_bgmc_op_single.

    TYPES: BEGIN OF ts_rap_bo_entity_key,
             uuid TYPE sysuuid_x16,
           END OF ts_rap_bo_entity_key.

    CLASS-METHODS run_via_bgpf
      IMPORTING i_rap_bo_entity_key      TYPE ts_rap_bo_entity_key
      EXPORTING e_process_monitor_string TYPE string
                e_state                  TYPE string
      RAISING   cx_bgmc.

    CLASS-METHODS wait_and_log
      IMPORTING i_string TYPE string
      EXPORTING e_state  TYPE string
      RAISING   cx_bgmc.

    CLASS-METHODS run_via_bgpf_tx_uncontrolled
      IMPORTING i_rap_bo_entity_key             TYPE   ts_rap_bo_entity_key
      RETURNING VALUE(r_process_monitor_string) TYPE string
      RAISING   cx_bgmc.

    METHODS constructor
      IMPORTING i_rap_bo_entity_key TYPE ts_rap_bo_entity_key.

    CONSTANTS :
      BEGIN OF bgpf_state,
        unknown         TYPE c LENGTH 1 VALUE IS INITIAL,
        erroneous       TYPE c LENGTH 1 VALUE 1,
        new             TYPE c LENGTH 1 VALUE 2,
        running         TYPE c LENGTH 1 VALUE 3,
        successful      TYPE c LENGTH 1 VALUE 4,
        started_from_bo TYPE c LENGTH 1 VALUE 9,
      END OF bgpf_state.

  PRIVATE SECTION.
    TYPES ls_header TYPE STRUCTURE FOR READ RESULT zr_upl_je_ps\\journalentryheader.
    TYPES lt_items  TYPE TABLE FOR READ RESULT zr_upl_je_ps\\journalentryheader\_JournalEntryItem.
    TYPES: BEGIN OF ty_temp_data,
             uuid_h   TYPE uuid,
             uuid_upl TYPE uuid,
             EndUser  TYPE syuname,
             Cnt      TYPE int4,
             data     TYPE zst_je_res_data,
           END OF ty_temp_data.

    DATA header_uuid TYPE ts_rap_bo_entity_key-uuid.
    DATA je_tdata    TYPE STANDARD TABLE OF ty_temp_data.
    DATA je_sdata    TYPE ty_temp_data.

    CONSTANTS wait_time_in_seconds TYPE i VALUE 5.

    METHODS post_je IMPORTING iv_header TYPE ls_header
                              iv_items  TYPE lt_items
                    EXPORTING ev_data   TYPE zst_je_res_data.

    METHODS post_je_manual IMPORTING iv_header TYPE ls_header
                                     iv_items  TYPE lt_items
                           EXPORTING ev_data   TYPE zst_je_res_data.

ENDCLASS.



CLASS ZBGPFCL_POST_JE_PS IMPLEMENTATION.


  METHOD constructor.
    header_uuid = i_rap_bo_entity_key-uuid.
  ENDMETHOD.


  METHOD if_bgmc_op_single_tx_uncontr~execute.
    " implement if uncontrolled behavior is needed, e.g. commit work statements
  ENDMETHOD.


  METHOD if_bgmc_op_single~execute.
    DATA update      TYPE TABLE FOR UPDATE zr_upl_je_ps\\JournalEntryHeader.
    DATA update_line TYPE STRUCTURE FOR UPDATE zr_upl_je_ps\\JournalEntryHeader.
    DATA ls_data     TYPE zst_je_res_data.
    DATA ls_log      TYPE ztb_je_log_ps.
    DATA lt_log      TYPE STANDARD TABLE OF ztb_je_log_ps.
    DATA lv_msg      TYPE string.

    WAIT UP TO wait_time_in_seconds SECONDS.

    READ ENTITIES OF zr_upl_je_ps
         ENTITY JournalEntryHeader
         ALL FIELDS
         WITH VALUE #( ( %is_draft  = if_abap_behv=>mk-off
                         %key-uuidh = header_uuid ) )
         RESULT DATA(lt_header)
         " TODO: variable is assigned but never used (ABAP cleaner)
         FAILED DATA(failed).

    IF lt_header IS INITIAL.
      RETURN.
    ENDIF.

    READ ENTITIES OF zr_upl_je_ps
         ENTITY JournalEntryHeader BY \_JournalEntryItem
         ALL FIELDS WITH
         CORRESPONDING #( lt_header )
         RESULT DATA(lt_items).

    LOOP AT lt_header INTO DATA(ls_header)
         WHERE     Manual   <> 'X'
               AND JENumber IS INITIAL
               AND Filename IS NOT INITIAL.

      post_je( EXPORTING iv_header = ls_header
                         iv_items  = lt_items
               IMPORTING ev_data   = ls_data ).

      IF ls_data IS NOT INITIAL.
        MOVE-CORRESPONDING ls_data TO je_sdata-data EXPANDING NESTED TABLES.
        je_sdata-uuid_h   = ls_header-uuidh.
        je_sdata-uuid_upl = ls_header-UuidUpl.
        je_sdata-enduser  = ls_header-EndUser.
        je_sdata-cnt      = ls_header-Cnt.
        APPEND je_sdata TO je_tdata.
        CLEAR  je_sdata.
      ENDIF.

    ENDLOOP.

    LOOP AT lt_header INTO ls_header
         WHERE     Manual    = 'X'
               AND JENumber IS INITIAL
               AND Filename IS INITIAL.

      post_je_manual( EXPORTING iv_header = ls_header
                                iv_items  = lt_items
                      IMPORTING ev_data   = ls_data ).

      IF ls_data IS NOT INITIAL.
        MOVE-CORRESPONDING ls_data TO je_sdata-data EXPANDING NESTED TABLES.
        je_sdata-uuid_h   = ls_header-uuidh.
        je_sdata-uuid_upl = ls_header-UuidUpl.
        je_sdata-enduser  = ls_header-EndUser.
        je_sdata-cnt      = ls_header-Cnt.
        APPEND je_sdata TO je_tdata.
        CLEAR  je_sdata.
      ENDIF.

    ENDLOOP.

    IF je_tdata IS INITIAL.
      RETURN.
    ELSE.
      GET TIME STAMP FIELD DATA(ts).
    ENDIF.

    LOOP AT lt_header INTO ls_header.

      LOOP AT je_tdata INTO je_sdata
           WHERE     uuid_h   = ls_header-uuidh
                 AND uuid_upl = ls_header-UuidUpl.

        update_line-JENumber      = je_sdata-data-journalentrycreateconfirmation-AccountingDocument.
        update_line-Fiscalyear    = je_sdata-data-journalentrycreateconfirmation-FiscalYear.
        update_line-Bukrs         = je_sdata-data-journalentrycreateconfirmation-CompanyCode.
        update_line-uuidh         = je_sdata-uuid_h.
        update_line-UuidUpl       = je_sdata-uuid_upl.
        update_line-EndUser       = je_sdata-enduser.
        update_line-Cnt           = je_sdata-cnt.
        update_line-LastChangedAt = ts.

        LOOP AT je_sdata-data-log-item ASSIGNING FIELD-SYMBOL(<f_log>).
          update_line-Status = COND #( WHEN <f_log>-typeid = `E` THEN `F` ELSE `S` ).
          CONCATENATE <f_log>-note lv_msg INTO lv_msg SEPARATED BY `.`.
          lv_msg = condense( lv_msg ).
        ENDLOOP.

        IF update_line-Status = `F`.
          CLEAR: update_line-JENumber,
                 update_line-Fiscalyear,
                 update_line-Url.
        ELSE.

          IF update_line-Bukrs IS INITIAL.
            update_line-Bukrs = '1710'.
          ENDIF.

          " Providing the host name is not necessary, making it more convenient when transporting to other environments.
          update_line-Url = |/ui#AccountingDocument-displayV2&/| &
                            |C_ManageJournalEntryTP(CompanyCode='{ update_line-Bukrs }',FiscalYear='{ update_line-Fiscalyear }',AccountingDocument='{ update_line-JENumber }')|.

        ENDIF.

        update_line-%is_draft = if_abap_behv=>mk-off.
        update_line-Xmwst     = zbgpfcl_calc_exc_rate=>bgpf_state-successful.
        ls_log-uuid_log              = xco_cp=>uuid( )->value.
        ls_log-belnr                 = update_line-JENumber.
        ls_log-status                = update_line-Status.
        ls_log-message_id            = '0'.
        ls_log-message_des           = lv_msg.
        ls_log-uuid_h                = update_line-uuidh.
        ls_log-uuid_upl              = update_line-UuidUpl.
        ls_log-end_user              = update_line-EndUser.
        ls_log-cnt                   = update_line-Cnt.
        ls_log-created_by            = cl_abap_context_info=>get_user_technical_name( ).
        ls_log-created_at            = ts.
        ls_log-local_last_changed_at = ts.
        ls_log-local_last_changed_by = cl_abap_context_info=>get_user_technical_name( ).
        ls_log-last_changed_at       = ts.

        APPEND ls_log TO lt_log.
        APPEND update_line TO update.

        CLEAR: ls_log,
               update_line.

      ENDLOOP.
    ENDLOOP.

    IF update IS NOT INITIAL.
      MODIFY ENTITIES OF zr_upl_je_ps
             ENTITY JournalEntryHeader
             UPDATE FIELDS ( JENumber
                             Bukrs
                             Fiscalyear
                             Status
                             Url
                             Xmwst
                             LastChangedAt )
             WITH update
             " TODO: variable is assigned but never used (ABAP cleaner)
             REPORTED DATA(reported_ready)
             " TODO: variable is assigned but never used (ABAP cleaner)
             FAILED DATA(failed_ready).
    ENDIF.

    IF lt_log IS NOT INITIAL.
      zcl_get_jenumber_ps=>get_instance( )->set_log_data( it_data = lt_log ).
    ENDIF.
  ENDMETHOD.


  METHOD post_je.
    DATA ls_header_je TYPE zst_post_je_h.
    DATA lt_item_je   TYPE ztt_post_je_item.
    DATA ls_item_je   TYPE zst_post_je_item.
    DATA lv_cnt       TYPE i VALUE IS INITIAL.

    " Call method to post JE
    DATA(lo_post_je) = NEW zcl_enh_post_je( ).
    ls_header_je-OriginalReferenceDocumentType = |BKPFF|.
    ls_header_je-BusinessTransactionType       = |RFBU|.
    ls_header_je-CompanyCode                   = iv_header-Bukrs.
    ls_header_je-AccountingDocumentType        = iv_header-Blart.
    ls_header_je-DocumentReferenceID           = ||.
    ls_header_je-DocumentHeaderText            = iv_header-Bktxt.
    ls_header_je-CreatedByUser                 = cl_abap_context_info=>get_user_technical_name( ).
    ls_header_je-DocumentDate                  = |{ iv_header-Bldat+0(4) }-{ iv_header-Bldat+4(2) }-{ iv_header-Bldat+6(2) }|.
    ls_header_je-PostingDate                   = |{ iv_header-Budat+0(4) }-{ iv_header-Budat+4(2) }-{ iv_header-Budat+6(2) }|.

    LOOP AT iv_items ASSIGNING FIELD-SYMBOL(<f_item>)
         WHERE uuidh = iv_header-uuidh.

      ls_item_je-ReferenceDocumentItem = lv_cnt + 1.
      CONDENSE ls_item_je-ReferenceDocumentItem NO-GAPS.

      ls_item_je-GLAccount                   = <f_item>-Hkont.
      ls_item_je-CompanyCode                 = |1710|.
      ls_item_je-AmountInTransactionCurrency = COND #( WHEN <f_item>-Wrsol <> 0
                                                       THEN |{ <f_item>-Wrsol * -1 SIGN = LEFT }|
                                                       ELSE |{ <f_item>-Wrhab * 1  SIGN = LEFT }| ).

      ls_item_je-DebitCreditCode             = COND #( WHEN <f_item>-Wrsol <> 0
                                                       THEN |H|
                                                       ELSE |S| ).

      ls_item_je-DocumentItemText            = <f_item>-Sgtxt.
      ls_item_je-AccountAssignment-costcenter            = |0017100001|.
      ls_item_je-AccountAssignment-profitcenter          = |RCUH|.
      ls_item_je-AccountAssignment-segment               = |1000_A|.
      ls_item_je-AccountAssignment-wbselement            = |RCUH|.
      ls_item_je-AccountAssignment-functionalarea        = |RCUHFA|.
      ls_item_je-AccountAssignment-accountassignmenttype = |PR|.
      ls_item_je-AccountAssignment-fund                  = |RCUHEX|.
      ls_item_je-AccountAssignment-grantid               = <f_item>-GrantID.
      ls_item_je-AccountAssignment-subbudgetcategory     = <f_item>-SubBudgetCategoryID.
      ls_item_je-AccountAssignment-subproject            = <f_item>-SubProjectCode.
      ls_item_je-AccountAssignment-budgetcategory        = <f_item>-BudgetCategoryID.

      APPEND ls_item_je TO lt_item_je.
      CLEAR  ls_item_je.

      lv_cnt += 1.
    ENDLOOP.

    lo_post_je->post_je( EXPORTING is_header = ls_header_je
                                   it_item   = lt_item_je
                         IMPORTING it_data   = ev_data ).
  ENDMETHOD.


  METHOD post_je_manual.
    DATA ls_header_je TYPE zst_post_je_h.
    DATA lt_item_je   TYPE ztt_post_je_item.
    DATA ls_item_je   TYPE zst_post_je_item.
    DATA lv_cnt       TYPE i VALUE IS INITIAL.

    " Call method to post JE
    DATA(lo_post_je) = NEW zcl_enh_post_je( ).
    ls_header_je-OriginalReferenceDocumentType = |BKPFF|.
    ls_header_je-BusinessTransactionType       = |RFBU|.
    ls_header_je-CompanyCode                   = iv_header-Bukrs.
    ls_header_je-AccountingDocumentType        = iv_header-Blart.
    ls_header_je-DocumentReferenceID           = ||.
    ls_header_je-DocumentHeaderText            = iv_header-Bktxt.
    ls_header_je-CreatedByUser                 = cl_abap_context_info=>get_user_technical_name( ).
    ls_header_je-DocumentDate                  = |{ iv_header-Bldat+0(4) }-{ iv_header-Bldat+4(2) }-{ iv_header-Bldat+6(2) }|.
    ls_header_je-PostingDate                   = |{ iv_header-Budat+0(4) }-{ iv_header-Budat+4(2) }-{ iv_header-Budat+6(2) }|.

    LOOP AT iv_items ASSIGNING FIELD-SYMBOL(<f_item>)
         WHERE uuidh = iv_header-uuidh.

      ls_item_je-ReferenceDocumentItem = lv_cnt + 1.
      CONDENSE ls_item_je-ReferenceDocumentItem NO-GAPS.

      ls_item_je-GLAccount                   = <f_item>-Hkont.
      ls_item_je-CompanyCode                 = |1710|.
      ls_item_je-AmountInTransactionCurrency = COND #( WHEN <f_item>-Wrsol <> 0
                                                       THEN |{ <f_item>-Wrsol * -1 SIGN = LEFT }|
                                                       ELSE |{ <f_item>-Wrhab * 1  SIGN = LEFT }| ).

      ls_item_je-DebitCreditCode             = COND #( WHEN <f_item>-Wrsol <> 0
                                                       THEN |H|
                                                       ELSE |S| ).

      ls_item_je-DocumentItemText            = <f_item>-Sgtxt.
      ls_item_je-AccountAssignment-costcenter            = |0017100001|.
      ls_item_je-AccountAssignment-profitcenter          = |RCUH|.
      ls_item_je-AccountAssignment-segment               = |1000_A|.
      ls_item_je-AccountAssignment-wbselement            = |RCUH|.
      ls_item_je-AccountAssignment-functionalarea        = |RCUHFA|.
      ls_item_je-AccountAssignment-accountassignmenttype = |PR|.
      ls_item_je-AccountAssignment-fund                  = |RCUHEX|.
      ls_item_je-AccountAssignment-grantid               = <f_item>-GrantID.
      ls_item_je-AccountAssignment-subbudgetcategory     = <f_item>-SubBudgetCategoryID.
      ls_item_je-AccountAssignment-subproject            = <f_item>-SubProjectCode.
      ls_item_je-AccountAssignment-budgetcategory        = <f_item>-BudgetCategoryID.

      APPEND ls_item_je TO lt_item_je.
      CLEAR ls_item_je.

      lv_cnt += 1.
    ENDLOOP.

    lo_post_je->post_je( EXPORTING is_header = ls_header_je
                                   it_item   = lt_item_je
                         IMPORTING it_data   = ev_data ).
  ENDMETHOD.


  METHOD run_via_bgpf.
    TRY.
        DATA(process_monitor) = cl_bgmc_process_factory=>get_default( )->create(
                                              )->set_name( |Post Custom JE Peoplesoft|
                                              )->set_operation(
                                                  NEW zbgpfcl_post_je_ps( i_rap_bo_entity_key = i_rap_bo_entity_key )
                                              )->save_for_execution( ).

        e_process_monitor_string = process_monitor->to_string( ).
        e_state = process_monitor->get_state( ).


      CATCH cx_bgmc INTO DATA(lx_bgmc).
        e_process_monitor_string = lx_bgmc->get_longtext( ).
    ENDTRY.
  ENDMETHOD.


  METHOD run_via_bgpf_tx_uncontrolled.
    TRY.
        DATA(process_monitor) = cl_bgmc_process_factory=>get_default( )->create(
                                              )->set_name( |Post Custom JE Peoplesoft|
                                              )->set_operation_tx_uncontrolled(
                                                  NEW zbgpfcl_post_je_ps( i_rap_bo_entity_key = i_rap_bo_entity_key )
                                              )->save_for_execution( ).

        r_process_monitor_string = process_monitor->to_string( ).

      CATCH cx_bgmc INTO DATA(lx_bgmc). " TODO: variable is assigned but never used (ABAP cleaner)
    ENDTRY.
  ENDMETHOD.


  METHOD wait_and_log.
    DATA(lo_process_monitor) = cl_bgmc_process_factory=>create_monitor_from_string( i_string ).
    GET TIME STAMP FIELD DATA(ts1).

    DO.

      GET TIME STAMP FIELD DATA(ts2).
      DATA(lv_diff) = cl_abap_tstmp=>subtract( tstmp1 = ts2
                                               tstmp2 = ts1 ).

      IF lv_diff > 60.
        EXIT.
      ENDIF.

      DATA(ld_state) = lo_process_monitor->get_state( ).
      e_state = ld_state.

      IF    ld_state = if_bgmc_process_monitor=>gcs_state-successful
         OR ld_state = if_bgmc_process_monitor=>gcs_state-erroneous.
        EXIT.
      ENDIF.

      CLEAR: ts2,
             lv_diff,
             ld_state.
    ENDDO.
  ENDMETHOD.
ENDCLASS.
