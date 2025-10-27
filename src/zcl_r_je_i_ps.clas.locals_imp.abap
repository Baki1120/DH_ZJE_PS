CLASS lhc_JournalEntryItem DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR JournalEntryItem RESULT result.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR JournalEntryItem RESULT result.

    METHODS addItems FOR MODIFY
      IMPORTING keys FOR ACTION JournalEntryItem~addItems.

    METHODS calculateTotalCredit FOR DETERMINE ON MODIFY
      IMPORTING keys FOR JournalEntryItem~calculateTotalCredit.

    METHODS calculateTotalDebit FOR DETERMINE ON MODIFY
      IMPORTING keys FOR JournalEntryItem~calculateTotalDebit.

    METHODS getGLAccount FOR DETERMINE ON MODIFY
      IMPORTING keys FOR JournalEntryItem~getGLAccount.

    METHODS setDefaultValues FOR DETERMINE ON MODIFY
      IMPORTING keys FOR JournalEntryItem~setDefaultValues.

    METHODS setItemNumber FOR DETERMINE ON SAVE
      IMPORTING keys FOR JournalEntryItem~setItemNumber.

    METHODS validateData FOR VALIDATE ON SAVE
      IMPORTING keys FOR JournalEntryItem~validateData.
    METHODS validateSubBudgetCategoryID FOR VALIDATE ON SAVE
      IMPORTING keys FOR JournalEntryItem~validateSubBudgetCategoryID.

    METHODS validateSubProjectCode FOR VALIDATE ON SAVE
      IMPORTING keys FOR JournalEntryItem~validateSubProjectCode.

ENDCLASS.

CLASS lhc_JournalEntryItem IMPLEMENTATION.

  METHOD get_instance_features.
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
          ENTITY JournalEntryItem
          ALL FIELDS WITH
          CORRESPONDING #( keys )
          RESULT FINAL(lt_items)
          FAILED failed.

    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryItem BY \_JournalEntryHeader
         ALL FIELDS WITH
         CORRESPONDING #( lt_items )
         RESULT FINAL(lt_header).

    IF lt_header IS INITIAL.
      RETURN.
    ENDIF.

    result = VALUE #(
        FOR ls_item IN lt_items
        ( %tky             = ls_item-%tky
          %action-addItems = COND #( WHEN lt_header[ 1 ]-Status = 'A' OR ls_item-%is_draft = if_abap_behv=>mk-off
                                     THEN if_abap_behv=>fc-o-disabled
                                     ELSE if_abap_behv=>fc-o-enabled )    ) ).
  ENDMETHOD.

  METHOD get_global_authorizations.
  ENDMETHOD.

  METHOD addItems.
    DATA lt_items_create TYPE TABLE FOR CREATE zr_upl_je_ps\\JournalEntryHeader\_JournalEntryItem.
    DATA ls_item         LIKE LINE OF lt_items_create.
    DATA lt_target       LIKE ls_item-%target.
    DATA ls_target       LIKE LINE OF lt_target.

    READ TABLE keys WITH KEY %cid = '' INTO FINAL(key_with_inital_cid).
    ASSERT key_with_inital_cid IS INITIAL.

    " JE Items
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryItem
         ALL FIELDS WITH CORRESPONDING #( keys )
         RESULT DATA(lt_item).

    LOOP AT lt_item ASSIGNING FIELD-SYMBOL(<f_item>).

      ls_target-%is_draft = <f_item>-%is_draft.
      ls_target-Waers     = |USD|.
      ls_target-uuidh     = <f_item>-uuidh.
      ls_target-UuidUpl   = <f_item>-UuidUpl.
      ls_target-EndUser   = <f_item>-EndUser.
      ls_target-Cnt       = <f_item>-Cnt.

      APPEND ls_target TO lt_target.
      CLEAR  ls_target.

      ls_item-%is_draft = <f_item>-%is_draft.
      ls_item-%target   = CORRESPONDING #( lt_target ).
      ls_item-uuidh     = <f_item>-uuidh.

      APPEND ls_item TO lt_items_create.
      CLEAR  ls_item.
    ENDLOOP.

    MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
           ENTITY JournalEntryHeader
           CREATE BY \_JournalEntryItem
           AUTO FILL CID WITH lt_items_create
           MAPPED DATA(lt_mapped)
           REPORTED reported
           FAILED failed.

    mapped = CORRESPONDING #( DEEP lt_mapped ).
  ENDMETHOD.

  METHOD calculateTotalCredit.
    " Read all parent UUIDs
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryItem BY \_JournalEntryHeader
         ALL FIELDS
         WITH CORRESPONDING #( keys )
         RESULT DATA(lt_header).

    " Trigger Re-Calculation on Root Node
    MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
           ENTITY JournalEntryHeader
           EXECUTE reCalcTotalCredit
           FROM CORRESPONDING #( lt_header ).
  ENDMETHOD.

  METHOD calculateTotalDebit.
    " Read all parent UUIDs
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryItem BY \_JournalEntryHeader
         ALL FIELDS
         WITH CORRESPONDING #( keys )
         RESULT DATA(lt_header).

    " Trigger Re-Calculation on Root Node
    MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
           ENTITY JournalEntryHeader
           EXECUTE reCalcTotalDebit
           FROM CORRESPONDING #( lt_header ).
  ENDMETHOD.

  METHOD getGLAccount.
    DATA lv_budget_category TYPE zsc_gl_mapping=>tys_yy_1_gl_mappingtype-budget_category.
    DATA lv_grant_id        TYPE zsc_gl_mapping=>tys_yy_1_gl_mappingtype-grant_id.
    DATA lv_sponsoredclass  TYPE zsc_gl_mapping=>tys_yy_1_gl_mappingtype-sponsored_class.
    DATA lv_glaccount       TYPE zsc_gl_mapping=>tys_yy_1_gl_mappingtype-glaccount_saknr.
    DATA lv_message         TYPE string.

    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryItem
         FIELDS ( GrantID BudgetCategoryID Hkont )
         WITH CORRESPONDING #( keys )
         RESULT DATA(lt_items).

    DELETE lt_items WHERE GrantID IS INITIAL AND BudgetCategoryID IS INITIAL.

    IF lt_items IS INITIAL.
      RETURN.
    ELSE.
      DATA(lo_get_gl) = NEW zcl_call_glmapping( ).
      CLEAR lv_message.
    ENDIF.

    LOOP AT lt_items ASSIGNING FIELD-SYMBOL(<f_item>).

      lv_budget_category = <f_item>-BudgetCategoryID.
      lv_grant_id = <f_item>-GrantID.

      lo_get_gl->get_gl( EXPORTING budget_category = lv_budget_category
                                   grant_id        = lv_grant_id
                         IMPORTING glaccount       = lv_glaccount
                                   sponsoredclass  = lv_sponsoredclass
                                   message         = lv_message ).

      IF lv_message = |Success|.
        <f_item>-Hkont          = lv_glaccount.
        <f_item>-SponsoredClass = lv_sponsoredclass.
      ENDIF.

    ENDLOOP.

    " Some notes: Cause we get event on these fields: modify { field BudgetCategoryID, GrantID; }
    " So we cannot update them, just update the field Hkont, SponsoredClass

    MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
           ENTITY JournalEntryItem
           UPDATE FIELDS ( Hkont SponsoredClass )
           WITH CORRESPONDING #( lt_items )
           REPORTED FINAL(upd_report).

    reported = CORRESPONDING #( DEEP upd_report ).
  ENDMETHOD.

  METHOD setDefaultValues.
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryItem
         FIELDS ( Waers )
         WITH CORRESPONDING #( keys )
         RESULT DATA(lt_items).

    " If Status is already set, do nothing
    DELETE lt_items WHERE Waers IS NOT INITIAL.
    IF lt_items IS INITIAL.
      RETURN.
    ENDIF.

    MODIFY ENTITIES OF zr_upl_je_ps IN LOCAL MODE
           ENTITY JournalEntryItem
           UPDATE FIELDS ( Waers )
           WITH VALUE #( FOR item IN lt_items
                         ( %tky  = item-%tky
                           Waers = |USD|     ) ).
  ENDMETHOD.

  METHOD setItemNumber.
  ENDMETHOD.

  METHOD validateData.
    DATA text             TYPE string.
    DATA lv_counter       TYPE i VALUE 0.
    DATA lv_message       TYPE string.
    DATA lt_business_data TYPE TABLE OF zsc_gl_mapping=>tys_yy_1_gl_mappingtype.

    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryItem
         ALL FIELDS WITH CORRESPONDING #( keys )
         RESULT DATA(lt_items).

    RETURN.

    IF lt_items IS INITIAL.
      RETURN.
    ELSE.
      DATA(lo_mapping) = NEW zcl_call_glmapping( ).

      lo_mapping->get_all_gl( IMPORTING business_data = lt_business_data
                                        message       = lv_message ).

      IF lv_message = |Success|.
        lv_message = |Budget Category does not currently exist in RCUH G/L Mapping Table.|.
      ENDIF.

    ENDIF.

    LOOP AT lt_items ASSIGNING FIELD-SYMBOL(<f_item>).

      lv_counter = sy-tabix.

      IF line_exists( lt_business_data[ budget_category = <f_item>-BudgetCategoryID ] ).
        CONTINUE.
      ENDIF.

      APPEND VALUE #( %key      = <f_item>-%key
                      %is_draft = <f_item>-%is_draft ) TO failed-JournalEntryItem.

      APPEND VALUE #( %key      = <f_item>-%key
                      %msg      = new_message_with_text(
                                      text     = |Line { lv_counter }: { lv_message }:{ <f_item>-BudgetCategoryID }|
                                      severity = if_abap_behv_message=>severity-error )
                      %is_draft = <f_item>-%is_draft ) TO reported-JournalEntryItem.

    ENDLOOP.
  ENDMETHOD.

  METHOD validateSubBudgetCategoryID.
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
         ENTITY JournalEntryItem
         FIELDS ( SubBudgetCategoryID )
         WITH CORRESPONDING #( keys )
         RESULT DATA(lt_items).

    LOOP AT lt_items ASSIGNING FIELD-SYMBOL(<f_item>)
         WHERE SubBudgetCategoryID IS NOT INITIAL.

      SELECT SINGLE COUNT( * )
        FROM ztb_sub_bud_cat
        WITH
        PRIVILEGED ACCESS
        WHERE sub_budcat_number = @<f_item>-SubBudgetCategoryID.

      IF sy-subrc <> 0.

        APPEND VALUE #( %tky = <f_item>-%tky ) TO failed-JournalEntryItem.

        APPEND VALUE #( %tky                         = <f_item>-%tky
                        %msg                         = new_message( id       = 'ZJE_MSG'
                                                                    number   = 007
                                                                    v1       = <f_item>-SubBudgetCategoryID
                                                                    severity = if_abap_behv_message=>severity-error )
                        %element-SubBudgetCategoryID = if_abap_behv=>mk-on ) TO reported-JournalEntryItem.

      ENDIF.

    ENDLOOP.

  ENDMETHOD.

  METHOD validateSubProjectCode.
    READ ENTITIES OF zr_upl_je_ps IN LOCAL MODE
           ENTITY JournalEntryItem
           FIELDS ( SubProjectCode )
           WITH CORRESPONDING #( keys )
           RESULT DATA(lt_items).

    LOOP AT lt_items ASSIGNING FIELD-SYMBOL(<f_item>)
         WHERE SubProjectCode IS NOT INITIAL.

      SELECT SINGLE COUNT( * )
        FROM ztb_sub_proj
        WITH
        PRIVILEGED ACCESS
        WHERE sub_project_number = @<f_item>-SubProjectCode.

      IF sy-subrc <> 0.

        APPEND VALUE #( %tky = <f_item>-%tky ) TO failed-JournalEntryItem.

        APPEND VALUE #( %tky                    = <f_item>-%tky
                        %msg                    = new_message( id       = 'ZJE_MSG'
                                                               number   = 008
                                                               v1       = <f_item>-SubProjectCode
                                                               severity = if_abap_behv_message=>severity-error )
                        %element-SubProjectCode = if_abap_behv=>mk-on ) TO reported-JournalEntryItem.

      ENDIF.

    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
