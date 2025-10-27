CLASS lhc_journalentryattachment DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR JournalEntryAttachment RESULT result.

ENDCLASS.


CLASS lhc_journalentryattachment IMPLEMENTATION.
  METHOD get_instance_features.
  ENDMETHOD.
ENDCLASS.


CLASS lsc_zr_upl_je DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified    REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.

ENDCLASS.


CLASS lsc_zr_upl_je IMPLEMENTATION.
  METHOD save_modified.
*    DATA lt_create TYPE TABLE OF ztb_je_h_ps.
*    DATA lt_delete TYPE TABLE OF ztb_je_h_ps.
*    DATA lt_update TYPE TABLE OF ztb_je_h_ps.
*
*    lt_create = CORRESPONDING #( create-JournalEntryHeader MAPPING FROM ENTITY ).
*    lt_delete = CORRESPONDING #( delete-JournalEntryHeader MAPPING FROM ENTITY ).
*    lt_update = CORRESPONDING #( update-JournalEntryHeader MAPPING FROM ENTITY ).
*    zcl_get_jenumber_ps=>get_instance( )->additional_save( it_create = lt_update
*                                                           it_delete = lt_delete ).

    " ---------------------------------------------------------------------
*    " Use BGPF and events for side effects--------------

    DATA events_to_be_raised TYPE TABLE FOR EVENT zr_upl_je_ps\\JournalEntryHeader~GetJENumber.
    DATA lt_job              TYPE STANDARD TABLE OF ztb_je_bg_ps.
    DATA ls_job              TYPE ztb_je_bg_ps.
    DATA lv_monitor          TYPE string.
    DATA lv_state            TYPE string.

    IF update-JournalEntryHeader IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT update-JournalEntryHeader ASSIGNING FIELD-SYMBOL(<f_update>).

      " Check if a process via bgpf shall be started
      IF     <f_update>-Xmwst          = zbgpfcl_post_je_ps=>bgpf_state-started_from_bo
         AND <f_update>-%control-Xmwst = if_abap_behv=>mk-on.

        GET TIME STAMP FIELD DATA(ts).
        ls_job-uuid_bg = xco_cp=>uuid( )->value.

        TRY.

            zbgpfcl_post_je_ps=>run_via_bgpf( EXPORTING i_rap_bo_entity_key      = <f_update>-%key
                                              IMPORTING e_process_monitor_string = lv_monitor
                                                        e_state                  = lv_state ).

*            zbgpfcl_post_je_ps=>wait_and_log( EXPORTING i_string = lv_monitor
*                                              IMPORTING e_state  = lv_state ).

            ls_job-name                  = lv_monitor.
            ls_job-msg                   = lv_state.
            ls_job-uuid_h                = <f_update>-uuidh.
            ls_job-status                = <f_update>-Xmwst.
            ls_job-bukrs                 = <f_update>-Bukrs.
            ls_job-belnr                 = <f_update>-JENumber.
            ls_job-gjahr                 = <f_update>-Fiscalyear.
            ls_job-created_by            = cl_abap_context_info=>get_user_technical_name( ).
            ls_job-local_last_changed_by = cl_abap_context_info=>get_user_technical_name( ).
            ls_job-local_last_changed_at = ts.
            ls_job-last_changed_at       = ts.
            ls_job-created_at            = ts.
            APPEND ls_job TO lt_job.

          CATCH cx_bgmc INTO DATA(bgpf_exception).
            " handle exception
            ls_job-msg                   = bgpf_exception->get_text( ).
            ls_job-uuid_h                = <f_update>-uuidh.
            ls_job-status                = <f_update>-Xmwst.
            ls_job-bukrs                 = <f_update>-Bukrs.
            ls_job-belnr                 = <f_update>-JENumber.
            ls_job-gjahr                 = <f_update>-Fiscalyear.
            ls_job-created_by            = cl_abap_context_info=>get_user_technical_name( ).
            ls_job-local_last_changed_by = cl_abap_context_info=>get_user_technical_name( ).
            ls_job-created_at            = ts.
            ls_job-local_last_changed_at = ts.
            ls_job-last_changed_at       = ts.
            APPEND ls_job TO lt_job.

        ENDTRY.

      ENDIF.

      " JENumber is updated via BGPF
      IF <f_update>-%control-JENumber = if_abap_behv=>mk-on.

        CLEAR events_to_be_raised.
        APPEND INITIAL LINE TO events_to_be_raised.
        events_to_be_raised[ 1 ] = CORRESPONDING #( <f_update> ).
        RAISE ENTITY EVENT zr_upl_je_ps\\JournalEntryHeader~GetJENumber FROM events_to_be_raised.

        GET TIME STAMP FIELD ts.
        ls_job-uuid_bg               = xco_cp=>uuid( )->value.
        ls_job-name                  = lv_monitor.
        ls_job-msg                   = lv_state.
        ls_job-uuid_h                = <f_update>-uuidh.
        ls_job-status                = <f_update>-Xmwst.
        ls_job-bukrs                 = <f_update>-Bukrs.
        ls_job-belnr                 = <f_update>-JENumber.
        ls_job-gjahr                 = <f_update>-Fiscalyear.
        ls_job-created_by            = cl_abap_context_info=>get_user_technical_name( ).
        ls_job-local_last_changed_by = cl_abap_context_info=>get_user_technical_name( ).
        ls_job-local_last_changed_at = ts.
        ls_job-last_changed_at       = ts.
        ls_job-created_at            = ts.
        APPEND ls_job TO lt_job.

      ENDIF.

      CLEAR: ts,
             ls_job,
             lv_state,
             lv_monitor.

    ENDLOOP.

    IF lt_job IS NOT INITIAL.
      zcl_get_jenumber_ps=>get_instance( )->write_log_job( it_job = lt_job ).
      CLEAR lt_job.
    ENDIF.

    cleanup_finalize( ).
  ENDMETHOD.

  METHOD cleanup_finalize.
    zcl_get_jenumber_ps=>get_instance( )->clean_up( ).
  ENDMETHOD.
ENDCLASS.


CLASS lhc_zr_upl_je_ps DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PUBLIC SECTION.
    CONSTANTS:
      BEGIN OF file_status,
        open        TYPE c LENGTH 1 VALUE 'O', " Open
        processing  TYPE c LENGTH 1 VALUE 'P', " Processing
        accepted    TYPE c LENGTH 1 VALUE 'A', " Accepted
        rejected    TYPE c LENGTH 1 VALUE 'X', " Rejected
        completed   TYPE c LENGTH 1 VALUE 'C', " Done
        header_fail TYPE c LENGTH 1 VALUE '1', " Header fail
        item_fail   TYPE c LENGTH 1 VALUE '1', " Item fail
        log_fail    TYPE c LENGTH 1 VALUE '1', " Log fail
      END OF file_status.

  PRIVATE SECTION.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR JournalEntryFile RESULT result.

    METHODS earlynumbering_create FOR NUMBERING
      IMPORTING entities FOR CREATE JournalEntryFile.

    METHODS getdata FOR MODIFY
      IMPORTING keys FOR ACTION JournalEntryFile~getdata RESULT result.

    METHODS postdata FOR MODIFY
      IMPORTING keys FOR ACTION JournalEntryFile~postdata RESULT result.

    METHODS setstatustoopen FOR DETERMINE ON MODIFY
      IMPORTING keys FOR JournalEntryFile~setstatustoopen.

    METHODS getExcelData FOR DETERMINE ON SAVE
      IMPORTING keys FOR JournalEntryFile~getExcelData.

    METHODS writeLog FOR DETERMINE ON SAVE
      IMPORTING keys FOR JournalEntryFile~writeLog.

    METHODS updBatchStatus FOR MODIFY
      IMPORTING keys FOR ACTION JournalEntryFile~updBatchStatus.
*    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
*      IMPORTING keys REQUEST requested_authorizations FOR JournalEntryFile RESULT result.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR journalentryfile RESULT result.

    TYPES: BEGIN OF ty_excel,
             id                  TYPE string, " 1
             bldat               TYPE string, " 2
             budat               TYPE string, " 3
             budgetcategoryid    TYPE string, " 4
             grantid             TYPE string, " 5
             hkont               TYPE string, " 6
             subprojectcode      TYPE string, " 7
             subbudgetcategoryid TYPE string, " 8
             sgtxt               TYPE string, " 9
             wrsol               TYPE string, " 10 Debit Amount (WRSOL)
             wrhab               TYPE string, " 11 Credit Amount (WRHAB)
             mwskz               TYPE string, " 12
             txjcd               TYPE string, " 13
           END OF ty_excel,
           tt_row TYPE STANDARD TABLE OF ty_excel.
    TYPES: BEGIN OF ty_data,
             id                  TYPE ztb_je_h_ps-id,                  " 1
             bldat               TYPE ztb_je_h_ps-bldat,               " 2
             budat               TYPE ztb_je_h_ps-budat,               " 3
             budgetcategoryid    TYPE ztb_je_i_ps-budgetcategoryid,    " 4
             grantid             TYPE ztb_je_i_ps-grantid,             " 5
             hkont               TYPE ztb_je_i_ps-hkont,               " 6
             subprojectcode      TYPE ztb_je_i_ps-subprojectcode,      " 7
             subbudgetcategoryid TYPE ztb_je_i_ps-subbudgetcategoryid, " 8
             sgtxt               TYPE ztb_je_i_ps-sgtxt,               " 9
             wrsol               TYPE ztb_je_i_ps-wrsol,               " 10
             wrhab               TYPE ztb_je_i_ps-wrhab,               " 11
             mwskz               TYPE ztb_je_i_ps-mwskz,               " 12
             txjcd               TYPE ztb_je_i_ps-txjcd,               " 13
           END OF ty_data,
           tt_data TYPE STANDARD TABLE OF ty_data WITH DEFAULT KEY.
ENDCLASS.


CLASS lhc_zr_upl_je_ps IMPLEMENTATION.
  METHOD get_instance_features.
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryFile
         ALL FIELDS WITH
         CORRESPONDING #( keys )
         RESULT FINAL(lt_file)
         FAILED failed.

    result = VALUE #( FOR ls_file IN lt_file
                      ( %tky         = ls_file-%tky
                        %action-edit = COND #( WHEN ls_file-Status = file_status-completed
                                                 OR ls_file-Status = file_status-rejected
                                               THEN if_abap_behv=>fc-o-disabled
                                               ELSE if_abap_behv=>fc-o-enabled )
                        %delete      = COND #( WHEN ls_file-Status = file_status-completed
                                                 OR ls_file-Status = file_status-rejected
                                               THEN if_abap_behv=>fc-o-disabled
                                               ELSE if_abap_behv=>fc-o-enabled )
                        %update      = COND #( WHEN ls_file-Status = file_status-completed
                                                 OR ls_file-Status = file_status-rejected
                                               THEN if_abap_behv=>fc-o-disabled
                                               ELSE if_abap_behv=>fc-o-enabled ) ) ).
  ENDMETHOD.

  METHOD earlynumbering_create.
    LOOP AT entities
         ASSIGNING FIELD-SYMBOL(<f_entities>)
         WHERE uuidupl IS NOT INITIAL.

      APPEND CORRESPONDING #( <f_entities> ) TO mapped-journalentryfile.

    ENDLOOP.

    DATA(lt_file) = entities.
    DELETE lt_file WHERE uuidupl IS NOT INITIAL.

    IF lt_file IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_file ASSIGNING <f_entities>.

      TRY.
          <f_entities>-uuidupl = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
        CATCH cx_uuid_error.
          LOOP AT lt_file ASSIGNING <f_entities>.
            APPEND VALUE #( %cid      = <f_entities>-%cid
                            %key      = <f_entities>-%key
                            %is_draft = <f_entities>-%is_draft )
                   TO reported-journalentryfile.
            APPEND VALUE #( %cid      = <f_entities>-%cid
                            %key      = <f_entities>-%key
                            %is_draft = <f_entities>-%is_draft )
                   TO failed-journalentryfile.
          ENDLOOP.
          EXIT.
      ENDTRY.

      <f_entities>-enduser = sy-uname.
      " Get max requirement no
      SELECT SINGLE FROM ztb_upl_je_ps
        FIELDS MAX( cnt ) + 1
        WHERE end_user = @sy-uname
        INTO @FINAL(max_cnt).

      SELECT SINGLE FROM ztb_upl_jed_ps
        FIELDS MAX( cnt ) + 1
        WHERE enduser = @sy-uname
        INTO @FINAL(max_cnt_d).

      IF max_cnt = max_cnt_d.
        <f_entities>-cnt = max_cnt + 1.
      ELSEIF max_cnt_d > max_cnt.
        <f_entities>-cnt = max_cnt_d.
      ELSE.
        <f_entities>-cnt = max_cnt.
      ENDIF.

      APPEND VALUE #( %cid      = <f_entities>-%cid
                      %key      = <f_entities>-%key
                      %is_draft = <f_entities>-%is_draft )
             TO mapped-journalentryfile.
    ENDLOOP.
  ENDMETHOD.

  METHOD getdata.
  ENDMETHOD.

  METHOD postdata.
  ENDMETHOD.

  METHOD setstatustoopen.
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryFile
         FIELDS ( status )
         WITH CORRESPONDING #( keys )
         RESULT DATA(lt_file).

    " If Status is already set, do nothing
    DELETE lt_file WHERE status IS NOT INITIAL.
    IF lt_file IS INITIAL.
      RETURN.
    ENDIF.

    MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
           ENTITY JournalEntryFile
           UPDATE FIELDS ( status )
           WITH VALUE #( FOR ls_file IN lt_file
                         ( %tky   = ls_file-%tky
                           status = file_status-open ) ).
  ENDMETHOD.

  METHOD writeLog.
    DATA lt_create_je_l TYPE TABLE FOR CREATE zr_upl_je_ps\\JournalEntryHeader\_JournalEntryLog.
    DATA lv_log_tabix   TYPE sy-tabix.

    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryFile
         FIELDS ( status Filename )
         WITH CORRESPONDING #( keys )
         RESULT DATA(lt_file).

    " If Status is already set, do nothing
    DELETE lt_file WHERE Filename IS NOT INITIAL OR status IS INITIAL.

    IF lt_file IS INITIAL.
      RETURN.
    ENDIF.

    GET TIME STAMP FIELD DATA(ts).

    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryFile BY \_JournalEntryHeader
         ALL FIELDS WITH
         CORRESPONDING #( lt_file )
         LINK DATA(header_links)
         RESULT DATA(lt_header).

    LOOP AT lt_header ASSIGNING FIELD-SYMBOL(<f_h_data>).

      lv_log_tabix = sy-tabix.
      TRY.
          DATA(lv_log_uuid) = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
        CATCH cx_uuid_error.
          ASSERT 1 = 2.
      ENDTRY.
      APPEND VALUE #( %is_draft = <f_h_data>-%is_draft
                      uuidh     = <f_h_data>-uuidh
                      %target   = VALUE #( ( %cid               = lv_log_uuid && lv_log_tabix
                                             %is_draft          = <f_h_data>-%is_draft
                                             uuidlog            = lv_log_uuid
                                             belnr              = ''
                                             Status             = 'S'
                                             MessageId          = '0'
                                             MessageDes         = |Journal entry saved.|
                                             UuidH              = <f_h_data>-uuidh
                                             UuidUpl            = <f_h_data>-UuidUpl
                                             EndUser            = <f_h_data>-EndUser
                                             Cnt                = <f_h_data>-Cnt
                                             createdby          = <f_h_data>-createdby
                                             createdat          = <f_h_data>-createdat
                                             locallastchangedby = <f_h_data>-locallastchangedby
                                             locallastchangedat = <f_h_data>-locallastchangedat
                                             lastchangedat      = ts ) ) )
             TO lt_create_je_l.
    ENDLOOP.

    IF lt_create_je_l IS NOT INITIAL.
      MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
             ENTITY JournalEntryHeader
             CREATE BY \_JournalEntryLog
             FIELDS ( UuidLog
                      Belnr
                      Status
                      MessageId
                      MessageDes
                      UuidH
                      UuidUpl
                      EndUser
                      Cnt
                      CreatedBy
                      CreatedAt
                      LocalLastChangedAt
                      LocalLastChangedBy
                      LastChangedAt )
             WITH lt_create_je_l
             FAILED DATA(lt_log_fail).
    ENDIF.
  ENDMETHOD.

  METHOD getexceldata.
    DATA lt_rows        TYPE tt_row.
    DATA ls_row         TYPE ty_excel.
    DATA lt_create_je_h TYPE TABLE FOR CREATE zr_upl_je_ps\\JournalEntryFile\_JournalEntryHeader.
    DATA lt_create_je_i TYPE TABLE FOR CREATE zr_upl_je_ps\\JournalEntryHeader\_JournalEntryItem.
    DATA lt_create_je_l TYPE TABLE FOR CREATE zr_upl_je_ps\\JournalEntryHeader\_JournalEntryLog.
    DATA lv_sub_1       TYPE string.
    DATA lv_sub_2       TYPE string.

    " Read the parent instance
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryFile
         ALL FIELDS WITH
         CORRESPONDING #( keys )
         RESULT FINAL(lt_inv).

    " Get attachment value from the instance
    IF lt_inv IS INITIAL.
      RETURN.
    ELSE.
      FINAL(lv_attachment) = lt_inv[ 1 ]-Attachment.
      FINAL(lv_filename) = lt_inv[ 1 ]-Filename.
    ENDIF.

    IF lv_attachment IS INITIAL.
      RETURN.
    ENDIF.

    IF lv_filename CS '.txt'.

      DATA(lt_data) = xco_cp=>xstring( lv_attachment
        )->as_string( xco_cp_character=>code_page->utf_8
        )->split( |{ cl_abap_char_utilities=>cr_lf }| )->value.

      IF to_upper( lv_filename ) CS 'HJVFDTLP'.
        "       24040401MA6112591     2097   -0000000026JE0017810P        Gough,W 09/16/23 - Curren

        LOOP AT lt_data ASSIGNING FIELD-SYMBOL(<f_data_text>).

          ls_row-bldat            = |20{ <f_data_text>+0(6) }|.
          ls_row-budat            = |20{ <f_data_text>+0(6) }|.
          ls_row-grantid          = <f_data_text>+10(7).
          ls_row-budgetcategoryid = <f_data_text>+22(4).
          ls_row-sgtxt            = |{ <f_data_text>+40(10) },{ <f_data_text>+58(25) }|.
          ls_row-id               = 1.

          IF <f_data_text>+29(1) = '-'.

            lv_sub_2 = shift_left( val    = <f_data_text>+29(11)
                                   places = 9 ).
            lv_sub_1 = shift_right( val    = <f_data_text>+29(11)
                                    places = 2 ).

            REPLACE ALL OCCURRENCES OF `-` IN lv_sub_1 WITH ``.
            SHIFT lv_sub_1 LEFT DELETING LEADING `0`.

            IF lv_sub_1 IS INITIAL.
              ls_row-wrsol = |0.{ lv_sub_2 }|.
            ELSE.
              ls_row-wrsol = |{ lv_sub_1 }.{ lv_sub_2 }|.
            ENDIF.

          ELSE.

            lv_sub_2 = shift_left( val    = <f_data_text>+29(11)
                                   places = 9 ).
            lv_sub_1 = shift_right( val    = <f_data_text>+29(11)
                                    places = 2 ).

            REPLACE ALL OCCURRENCES OF `-` IN lv_sub_1 WITH ``.
            SHIFT lv_sub_1 LEFT DELETING LEADING `0`.

            IF lv_sub_1 IS INITIAL.
              ls_row-wrhab = |0.{ lv_sub_2 }|.
            ELSE.
              ls_row-wrhab = |{ lv_sub_1 }.{ lv_sub_2 }|.
            ENDIF.

          ENDIF.

          APPEND ls_row TO lt_rows.
          CLEAR  ls_row.
        ENDLOOP.
      ENDIF.

      IF to_upper( lv_filename ) CS 'PR003SRP'.
        " 0000093     0001   00009398496GRPE033124  A

        LOOP AT lt_data ASSIGNING FIELD-SYMBOL(<f_pr003srp>).

          ls_row-grantid          = <f_pr003srp>+2(7).
          ls_row-budgetcategoryid = <f_pr003srp>+14(4).
          ls_row-sgtxt            = <f_pr003srp>+32(10).
          ls_row-id               = 1.

          IF <f_pr003srp>+21(1) = `-`.

            lv_sub_2 = shift_left( val    = <f_pr003srp>+21(11)
                                   places = 9 ).
            lv_sub_1 = shift_right( val    = <f_pr003srp>+21(11)
                                    places = 2 ).

            REPLACE ALL OCCURRENCES OF `-` IN lv_sub_1 WITH ``.
            SHIFT lv_sub_1 LEFT DELETING LEADING `0`.

            IF lv_sub_1 IS INITIAL.
              ls_row-wrsol = |0.{ lv_sub_2 }|.
            ELSE.
              ls_row-wrsol = |{ lv_sub_1 }.{ lv_sub_2 }|.
            ENDIF.

          ELSE.

            lv_sub_2 = shift_left( val    = <f_pr003srp>+21(11)
                                   places = 9 ).
            lv_sub_1 = shift_right( val    = <f_pr003srp>+21(11)
                                    places = 2 ).

            REPLACE ALL OCCURRENCES OF `-` IN lv_sub_1 WITH ``.
            SHIFT lv_sub_1 LEFT DELETING LEADING `0`.

            IF lv_sub_1 IS INITIAL.
              ls_row-wrhab = |0.{ lv_sub_2 }|.
            ELSE.
              ls_row-wrhab = |{ lv_sub_1 }.{ lv_sub_2 }|.
            ENDIF.

          ENDIF.

          APPEND ls_row TO lt_rows.
          CLEAR  ls_row.
        ENDLOOP.

      ENDIF.

    ELSEIF lv_filename CS '.pdf'.

      DATA ls_pdf   TYPE zst_pdf_file_01.
      DATA lv_fail  TYPE abap_boolean.
      DATA lv_fname TYPE string.

      IF to_upper( lv_filename ) CS 'HJVFDTLP'.
        lv_fname = 'HJVFDTLP'.
      ELSEIF to_upper( lv_filename ) CS 'PR003SRP'.
        lv_fname = 'PR003SRP'.
      ELSE.
        RETURN.
      ENDIF.

      DATA(lv_pdf) = xco_cp=>xstring( lv_attachment )->as_string(
                                                        io_conversion = xco_cp_binary=>text_encoding->base64 )->value.
      DATA(lo_pdf) = NEW zcl_enh_post_je( ).

      lo_pdf->read_pdf_01( EXPORTING is_data  = lv_pdf
                                     is_fname = lv_fname
                           IMPORTING it_data  = ls_pdf
                                     iv_fail  = lv_fail ).

      IF lv_fail = abap_false.
        LOOP AT ls_pdf-item ASSIGNING FIELD-SYMBOL(<f_pdf>).

          ls_row-bldat            = <f_pdf>-bldat.
          ls_row-budat            = <f_pdf>-budat.
          ls_row-grantid          = <f_pdf>-grantid.
          ls_row-budgetcategoryid = <f_pdf>-budgetcategoryid.
          ls_row-sgtxt            = <f_pdf>-sgtxt.
          ls_row-id               = 1.

          IF <f_pdf>-amount+0(1) = '-'.

            lv_sub_2 = shift_left( val    = <f_pdf>-amount
                                   places = 9 ).
            lv_sub_1 = shift_right( val    = <f_pdf>-amount
                                    places = 2 ).

            REPLACE ALL OCCURRENCES OF `-` IN lv_sub_1 WITH ``.
            SHIFT lv_sub_1 LEFT DELETING LEADING `0`.

            IF lv_sub_1 IS INITIAL.
              ls_row-wrsol = |0.{ lv_sub_2 }|.
            ELSE.
              ls_row-wrsol = |{ lv_sub_1 }.{ lv_sub_2 }|.
            ENDIF.

          ELSE.

            lv_sub_2 = shift_left( val    = <f_pdf>-amount
                                   places = 9 ).
            lv_sub_1 = shift_right( val    = <f_pdf>-amount
                                    places = 2 ).

            REPLACE ALL OCCURRENCES OF `-` IN lv_sub_1 WITH ``.
            SHIFT lv_sub_1 LEFT DELETING LEADING `0`.

            IF lv_sub_1 IS INITIAL.
              ls_row-wrhab = |0.{ lv_sub_2 }|.
            ELSE.
              ls_row-wrhab = |{ lv_sub_1 }.{ lv_sub_2 }|.
            ENDIF.
          ENDIF.

          APPEND ls_row TO lt_rows.
          CLEAR  ls_row.

        ENDLOOP.
      ENDIF.

    ELSE.

      FINAL(lo_xlsx) = xco_cp_xlsx=>document->for_file_content( iv_file_content = lv_attachment )->read_access( ).
      FINAL(lo_worksheet) = lo_xlsx->get_workbook( )->worksheet->at_position( 1 ). " First worksheet
      FINAL(lo_selection_pattern) = xco_cp_xlsx_selection=>pattern_builder->simple_from_to( )->get_pattern( ).

      " TODO: variable is assigned but never used (ABAP cleaner)
      FINAL(lo_execute) = lo_worksheet->select( lo_selection_pattern
        )->row_stream(
        )->operation->write_to( REF #( lt_rows ) )->if_xco_xlsx_ra_operation~execute( ).

      DELETE lt_rows INDEX 1.
      DELETE lt_rows WHERE id IS INITIAL.

    ENDIF.

    IF lt_rows IS INITIAL.
      RETURN.
    ELSE.
      FINAL(lt_conv) = CORRESPONDING tt_data( lt_rows ).
      FINAL(lv_lines) = lines( lt_conv ).
      DATA(lt_temp) = CORRESPONDING tt_data( lt_rows ).
      SORT lt_temp BY id ASCENDING.
    ENDIF.

    CLEAR: lt_create_je_h,
           lt_create_je_i,
           lt_create_je_l.
    GET TIME STAMP FIELD DATA(ts).

    LOOP AT lt_inv ASSIGNING FIELD-SYMBOL(<f_file>).

      LOOP AT lt_conv INTO DATA(ls_conv)
           GROUP BY ( id = ls_conv-id )
           ASCENDING
           ASSIGNING FIELD-SYMBOL(<f_group>).

        READ TABLE lt_temp
             ASSIGNING FIELD-SYMBOL(<f_row>)
             WITH KEY id = <f_group>-id BINARY SEARCH.

        IF sy-subrc = 0.
          DATA(lv_index_h) = sy-tabix.
          TRY.
              DATA(lv_uuid_h) = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
            CATCH cx_uuid_error.
              ASSERT 1 = 0.
          ENDTRY.

          APPEND VALUE #( %is_draft = <f_file>-%is_draft
                          uuidupl   = <f_file>-UuidUpl
                          enduser   = <f_file>-EndUser
                          cnt       = <f_file>-Cnt
                          %target   = VALUE #( ( %cid               = lv_uuid_h && lv_index_h
                                                 %is_draft          = <f_file>-%is_draft
                                                 uuidh              = lv_uuid_h
                                                 id                 = <f_row>-id
                                                 bukrs              = |1710|
                                                 blart              = |SA|
                                                 bldat              = <f_row>-bldat
                                                 budat              = <f_row>-budat
                                                 bktxt              = |Upload JE Document|
                                                 waers              = |USD|
                                                 uuidupl            = <f_file>-UuidUpl
                                                 enduser            = <f_file>-EndUser
                                                 cnt                = <f_file>-Cnt
                                                 Filename           = <f_file>-Filename
                                                 createdby          = <f_file>-createdby
                                                 createdat          = <f_file>-createdat
                                                 locallastchangedby = <f_file>-locallastchangedby
                                                 locallastchangedat = <f_file>-locallastchangedat
                                                 lastchangedat      = ts ) ) ) TO lt_create_je_h.
        ENDIF.

        LOOP AT GROUP <f_group> ASSIGNING FIELD-SYMBOL(<f_data>).
          DATA(lv_index_i) = sy-tabix.
          TRY.
              DATA(lv_uuid_i) = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
            CATCH cx_uuid_error.
              ASSERT 1 = 0.
          ENDTRY.

          APPEND VALUE #( %is_draft = <f_file>-%is_draft
                          uuidh     = lv_uuid_h
                          %target   = VALUE #( ( %cid                = lv_uuid_i && lv_index_i
                                                 %is_draft           = <f_file>-%is_draft
                                                 uuidi               = lv_uuid_i
                                                 id                  = ls_conv-id
                                                 hkont               = <f_data>-hkont
                                                 sgtxt               = <f_data>-sgtxt
                                                 wrsol               = <f_data>-wrsol
                                                 wrhab               = <f_data>-wrhab
                                                 mwskz               = <f_data>-mwskz
                                                 txjcd               = <f_data>-txjcd
                                                 hbkid               = |FHB1| "<f_data>-hbkid
                                                 hktid               = |FHB1| "<f_data>-hktid
                                                 grantid             = <f_data>-grantid
                                                 budgetcategoryid    = <f_data>-budgetcategoryid
                                                 subprojectcode      = <f_data>-subprojectcode
                                                 subbudgetcategoryid = <f_data>-subbudgetcategoryid
                                                 Waers               = |USD| " ls_conv-waers
                                                 uuidh               = lv_uuid_h
                                                 uuidupl             = <f_file>-UuidUpl
                                                 enduser             = <f_file>-EndUser
                                                 cnt                 = <f_file>-Cnt
                                                 createdby           = <f_file>-createdby
                                                 createdat           = <f_file>-createdat
                                                 locallastchangedby  = <f_file>-locallastchangedby
                                                 locallastchangedat  = <f_file>-locallastchangedat
                                                 lastchangedat       = ts ) ) ) TO lt_create_je_i.

        ENDLOOP.

      ENDLOOP.
    ENDLOOP.

    IF lt_create_je_h IS NOT INITIAL.
      MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
             ENTITY JournalEntryFile
             CREATE BY \_JournalEntryHeader
             FIELDS (    uuidh
                         id
                         bukrs
                         blart
                         bldat
                         budat
                         monat
                         bktxt
                         waers
                         ldgrp
                         KursfExt
                         wwert
                         xblnr
                         PargbHdr
                         fulfilldate
                         xmwst
                         uuidupl
                         enduser
                         cnt
                         Filename
                         CreatedAt
                         CreatedBy
                         LocalLastChangedAt
                         LocalLastChangedBy
                         LastChangedAt )
             WITH lt_create_je_h
             MAPPED DATA(lt_h_map)
             REPORTED DATA(lt_h_report)
             FAILED DATA(lt_h_fail).

      IF lt_create_je_i IS NOT INITIAL.
        MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
               ENTITY JournalEntryHeader
               CREATE BY \_JournalEntryItem
               FIELDS ( uuidi
                       id
                       hkont
                       sgtxt
                       wrsol
                       wrhab
                       dmbtr
                       dmbe2
                       mwskz
                       txjcd
                       kostl
                       prctr
                       aufnr
                       PsPosid
                       valut
                       hbkid
                       hktid
                       zuonr
                       vbund
                       segment
                       ProfKndnr
                       ProfArtnr
                       ProfKunre
                       GrantID
                       BudgetCategoryID
                       SubProjectCode
                       SubBudgetCategoryID
                       DocumentDate
                       PostingDate
                       Waers
                       uuidh
                       uuidupl
                       enduser
                       cnt
                       CreatedAt
                       CreatedBy
                       LocalLastChangedAt
                       LocalLastChangedBy
                       LastChangedAt )
               WITH lt_create_je_i
               MAPPED DATA(lt_i_map)
               FAILED DATA(lt_i_fail)
               REPORTED DATA(lt_i_report).
      ENDIF.

    ENDIF.

    LOOP AT lt_h_fail-journalentryheader ASSIGNING FIELD-SYMBOL(<f_h_fail>).

      DATA(lv_log_tabix) = sy-tabix.
      TRY.
          DATA(lv_log_uuid) = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
        CATCH cx_uuid_error.
          ASSERT 1 = 0.
      ENDTRY.

      APPEND VALUE #( %is_draft = <f_h_fail>-%is_draft
                      uuidh     = <f_h_fail>-uuidh
                      %target   = VALUE #( ( %cid               = lv_log_uuid && lv_log_tabix
                                             %is_draft          = <f_h_fail>-%is_draft
                                             uuidlog            = lv_log_uuid
                                             belnr              = ''
                                             Status             = 'F'
                                             MessageId          = '1'
                                             MessageDes         = |Upload failed (Header).|
                                             UuidH              = <f_h_fail>-uuidh
                                             UuidUpl            = <f_file>-UuidUpl
                                             EndUser            = <f_file>-EndUser
                                             Cnt                = <f_file>-Cnt
                                             createdby          = <f_file>-createdby
                                             createdat          = <f_file>-createdat
                                             locallastchangedby = <f_file>-locallastchangedby
                                             locallastchangedat = <f_file>-locallastchangedat
                                             lastchangedat      = ts ) ) )
             TO lt_create_je_l.
    ENDLOOP.

    LOOP AT lt_i_fail-JournalEntryItem ASSIGNING FIELD-SYMBOL(<f_i_fail>).
      LOOP AT lt_create_je_i ASSIGNING FIELD-SYMBOL(<f_item>).
        LOOP AT <f_item>-%target ASSIGNING FIELD-SYMBOL(<f_i_data>)
             WHERE uuidi = <f_i_fail>-uuidi.

          lv_log_tabix = sy-tabix.
          TRY.
              lv_log_uuid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
            CATCH cx_uuid_error.
              ASSERT 1 = 2.
          ENDTRY.

          APPEND VALUE #( %is_draft = <f_i_fail>-%is_draft
                          uuidh     = <f_i_data>-uuidh
                          %target   = VALUE #( ( %cid               = lv_log_uuid && lv_log_tabix
                                                 %is_draft          = <f_i_fail>-%is_draft
                                                 uuidlog            = lv_log_uuid
                                                 belnr              = ''
                                                 Status             = 'F'
                                                 MessageId          = '2'
                                                 MessageDes         = 'Upload failed (Items).'
                                                 UuidH              = <f_i_data>-uuidh
                                                 UuidUpl            = <f_file>-UuidUpl
                                                 EndUser            = <f_file>-EndUser
                                                 Cnt                = <f_file>-Cnt
                                                 createdby          = <f_file>-createdby
                                                 createdat          = <f_file>-createdat
                                                 locallastchangedby = <f_file>-locallastchangedby
                                                 locallastchangedat = <f_file>-locallastchangedat
                                                 lastchangedat      = ts ) ) )
                 TO lt_create_je_l.

        ENDLOOP.
      ENDLOOP.
    ENDLOOP.

    IF lt_create_je_l IS INITIAL.
      LOOP AT lt_create_je_h ASSIGNING FIELD-SYMBOL(<f_header>).
        LOOP AT <f_header>-%target ASSIGNING FIELD-SYMBOL(<f_h_data>).

          lv_log_tabix = sy-tabix.
          TRY.
              lv_log_uuid = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
            CATCH cx_uuid_error.
              ASSERT 1 = 2.
          ENDTRY.
          APPEND VALUE #( %is_draft = <f_h_data>-%is_draft
                          uuidh     = <f_h_data>-uuidh
                          %target   = VALUE #( ( %cid               = lv_log_uuid && lv_log_tabix
                                                 %is_draft          = <f_h_data>-%is_draft
                                                 uuidlog            = lv_log_uuid
                                                 belnr              = ''
                                                 Status             = 'S'
                                                 MessageId          = '0'
                                                 MessageDes         = |Journal entry saved.|
                                                 UuidH              = <f_h_data>-uuidh
                                                 UuidUpl            = <f_h_data>-UuidUpl
                                                 EndUser            = <f_h_data>-EndUser
                                                 Cnt                = <f_h_data>-Cnt
                                                 createdby          = <f_h_data>-createdby
                                                 createdat          = <f_h_data>-createdat
                                                 locallastchangedby = <f_h_data>-locallastchangedby
                                                 locallastchangedat = <f_h_data>-locallastchangedat
                                                 lastchangedat      = ts ) ) )
                 TO lt_create_je_l.
        ENDLOOP.

      ENDLOOP.

    ENDIF.

    IF lt_create_je_l IS NOT INITIAL.
      MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
             ENTITY JournalEntryHeader
             CREATE BY \_JournalEntryLog
             FIELDS ( UuidLog
                      Belnr
                      Status
                      MessageId
                      MessageDes
                      UuidH
                      UuidUpl
                      EndUser
                      Cnt
                      CreatedBy
                      CreatedAt
                      LocalLastChangedAt
                      LocalLastChangedBy
                      LastChangedAt )
             WITH lt_create_je_l
             FAILED DATA(lt_log_fail).
    ENDIF.

    " Update Status C for table Header
    MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
           ENTITY JournalEntryFile
           UPDATE FIELDS ( status Lines )
           WITH VALUE #(
               FOR ls_inv IN lt_inv
               ( %tky   = ls_inv-%tky
                 status = COND #( WHEN lt_h_fail-journalentryheader IS NOT INITIAL THEN file_status-header_fail
                                  WHEN lt_i_fail-JournalEntryItem IS NOT INITIAL   THEN file_status-item_fail
                                  WHEN lt_log_fail-journalentrylog IS NOT INITIAL  THEN file_status-log_fail
                                  ELSE                                                  file_status-processing )
                 Lines  = lv_lines ) ).
  ENDMETHOD.

  METHOD updBatchStatus.
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryFile
         FIELDS ( Status ) WITH CORRESPONDING #( keys )
         RESULT DATA(lt_je_file)
         ENTITY JournalEntryFile BY \_JournalEntryHeader
         FIELDS ( Status ) WITH CORRESPONDING #( keys )
         RESULT DATA(lt_je_header).

    LOOP AT lt_je_header TRANSPORTING NO FIELDS
         WHERE Status <> 'R' AND Status <> 'S'.
      EXIT.
    ENDLOOP.

    IF sy-subrc = 0.
      RETURN.
    ELSEIF line_exists( lt_je_header[ Status = 'R' ] ) AND line_exists( lt_je_header[ Status = 'S' ] ).
      RETURN.
    ELSE.

      LOOP AT lt_je_file ASSIGNING FIELD-SYMBOL(<f_file>).
        <f_file>-Status = 'C'.
      ENDLOOP.

      MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
             ENTITY JournalEntryFile
             UPDATE FIELDS ( Status )
             WITH CORRESPONDING #( lt_je_file )
             FAILED failed
             REPORTED reported.

    ENDIF.
  ENDMETHOD.

*  METHOD get_instance_authorizations.
*  ENDMETHOD.
*
  METHOD get_global_authorizations.
  ENDMETHOD.
ENDCLASS.
