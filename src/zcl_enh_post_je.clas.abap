CLASS zcl_enh_post_je DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_badi_interface.
    INTERFACES /pra/if_acct_doc_post_simulate.

    INTERFACES if_oo_adt_classrun.
    INTERFACES if_rap_query_provider.

    METHODS post_je IMPORTING is_header TYPE zst_post_je_h
                              it_item   TYPE ztt_post_je_item
                    EXPORTING it_data   TYPE zst_je_res_data.

    METHODS read_pdf_01 IMPORTING is_data  TYPE string
                                  is_fname TYPE string
                        EXPORTING it_data  TYPE zst_pdf_file_01
                                  iv_fail  TYPE abap_boolean
                                  iv_code  TYPE i
                                  iv_msg   TYPE string.

    METHODS read_grant IMPORTING is_filter TYPE string
                       EXPORTING it_data   TYPE zst_read_grant
                                 iv_fail   TYPE abap_boolean
                                 iv_code   TYPE i
                                 iv_msg    TYPE string.

    METHODS read_SponsCls IMPORTING is_filter TYPE string
                          EXPORTING it_data   TYPE zst_data_grantsponsoredclasses
                                    iv_fail   TYPE abap_boolean
                                    iv_code   TYPE i
                                    iv_msg    TYPE string.
ENDCLASS.



CLASS ZCL_ENH_POST_JE IMPLEMENTATION.


  METHOD /pra/if_acct_doc_post_simulate~acct_doc_line_validate.
  ENDMETHOD.


  METHOD /pra/if_acct_doc_post_simulate~determine_egroup.
  ENDMETHOD.


  METHOD /pra/if_acct_doc_post_simulate~determine_tpf.
  ENDMETHOD.


  METHOD /pra/if_acct_doc_post_simulate~map_acct_doc_line_to_fi.
  ENDMETHOD.


  METHOD /pra/if_acct_doc_post_simulate~process_detail.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
    DATA ls_data TYPE zst_je_res_data.
    DATA lv_fail TYPE abap_boolean VALUE abap_false.

    DATA(lv_time) = |{ xco_cp=>sy->date( )->year }-{ xco_cp=>sy->date( )->month }-{ xco_cp=>sy->date( )->day }| &
                    |T{ xco_cp=>sy->time( xco_cp_time=>time_zone->user )->hour }:| &
                    |{ xco_cp=>sy->time( xco_cp_time=>time_zone->user )->minute }:| &
                    |{ xco_cp=>sy->time( xco_cp_time=>time_zone->user )->second }.1234567Z|.

    TRY.

        FINAL(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
                                    comm_scenario  = 'Z_API_POST_JE'
                                    service_id     = 'Z_API_POST_JE_REST'
                                    comm_system_id = 'POST_JE' ).

        FINAL(lo_http_client) = cl_web_http_client_manager=>create_by_http_destination(
                                    i_destination = lo_destination ).

        FINAL(lo_request) = lo_http_client->get_http_request( ).

        lo_request->set_content_type( content_type = 'application/xml' ).

        lo_request->set_text(
            |<JournalEntryBulkCreateRequest>| &
            |  <MessageHeader>| &
            |      <ID>MSG_{ cl_abap_context_info=>get_system_date( ) }</ID>| &
            |      <CreationDateTime>{ lv_time }</CreationDateTime>| &
            |  </MessageHeader>| &
            |  <JournalEntryCreateRequest>| &
            |      <MessageHeader>| &
            |          <ID>SUB_MSG_2025-03-14</ID>| &
            |          <CreationDateTime>{ lv_time }</CreationDateTime>| &
            |      </MessageHeader>| &
            |      <JournalEntry>| &
            |          <OriginalReferenceDocumentType>BKPFF</OriginalReferenceDocumentType>| &
            |          <OriginalReferenceDocument/>| &
            |          <OriginalReferenceDocumentLogicalSystem/>| &
            |          <BusinessTransactionType>RFBU</BusinessTransactionType>| &
            |          <AccountingDocumentType>SA</AccountingDocumentType>| &
            |          <DocumentReferenceID>123</DocumentReferenceID>| &
            |          <DocumentHeaderText>Test JE Posting</DocumentHeaderText>| &
            |          <CreatedByUser>{ cl_abap_context_info=>get_user_technical_name( ) }</CreatedByUser>| &
            |          <CompanyCode>1710</CompanyCode>| &
            |          <DocumentDate>{ xco_cp=>sy->date( )->year }-{ xco_cp=>sy->date( )->month }-{ xco_cp=>sy->date( )->day }</DocumentDate>| &
            |          <PostingDate>{ xco_cp=>sy->date( )->year }-{ xco_cp=>sy->date( )->month }-{ xco_cp=>sy->date( )->day }</PostingDate>| &
            |          <Reference1InDocumentHeader>12345678901234567890</Reference1InDocumentHeader>| &
            |          <Reference2InDocumentHeader>1234567890</Reference2InDocumentHeader>| &
            |          <Item>| &
            |              <ReferenceDocumentItem>1</ReferenceDocumentItem>| &
            |              <GLAccount>0061000120</GLAccount>| &
            |              <CompanyCode>1710</CompanyCode>| &
            |              <AmountInTransactionCurrency currencyCode="USD">1000</AmountInTransactionCurrency>| &
            |              <DebitCreditCode>S</DebitCreditCode>| &
            |              <DocumentItemText>Test Item 1</DocumentItemText>| &
            |              <AccountAssignment>| &
            |                  <CostCenter>0017100001</CostCenter>| &
            |                  <ProfitCenter>RCUH</ProfitCenter>| &
            |                  <Segment>1000_A </Segment>| &
            |                  <WBSElement>RCUH</WBSElement>| &
            |                  <FunctionalArea>RCUHFA</FunctionalArea>| &
            |                  <AccountAssignmentType>PR</AccountAssignmentType>| &
            |                  <Fund>RCUHIN</Fund>| &
            |                  <Grant>NRG</Grant>| &
            |                  <SubProject>TEST</SubProject>| &
            |                  <SubBudgetCategory>DUNGVT</SubBudgetCategory>| &
            |                  <BudgetCategory>DUNGVT</BudgetCategory>| &
            |              </AccountAssignment>| &
            |          </Item>| &
            |          <Item>| &
            |              <ReferenceDocumentItem>2</ReferenceDocumentItem>| &
            |              <GLAccount>0061000120</GLAccount>| &
            |              <CompanyCode>1710</CompanyCode>| &
            |              <AmountInTransactionCurrency currencyCode="USD">-1000</AmountInTransactionCurrency>| &
            |              <DebitCreditCode>H</DebitCreditCode>| &
            |              <DocumentItemText>Test Item 2</DocumentItemText>| &
            |              <AccountAssignment>| &
            |                  <CostCenter>0017100001</CostCenter>| &
            |                  <ProfitCenter>RCUH</ProfitCenter>| &
            |                  <Segment>1000_A </Segment>| &
            |                  <WBSElement>RCUH</WBSElement>| &
            |                  <FunctionalArea>RCUHFA</FunctionalArea>| &
            |                  <AccountAssignmentType>PR</AccountAssignmentType>| &
            |                  <Fund>RCUHIN</Fund>| &
            |                  <Grant>NRG</Grant>| &
            |                  <SubProject>TEST</SubProject>| &
            |                  <SubBudgetCategory>DUNGVT</SubBudgetCategory>| &
            |                  <BudgetCategory>DUNGVT</BudgetCategory>| &
            |              </AccountAssignment>| &
            |          </Item>| &
            |      </JournalEntry>| &
            |  </JournalEntryCreateRequest>| &
            |</JournalEntryBulkCreateRequest>| ).

        FINAL(lo_response) = lo_http_client->execute( i_method = if_web_http_client=>get ).
        FINAL(lv_results) = lo_response->get_text( ).
        FINAL(lv_status) = lo_response->get_status( ).

      CATCH cx_root INTO FINAL(lx_exception).
        out->write( lx_exception->get_text( ) ).
        lv_fail = abap_true.
    ENDTRY.

    TRY.

        xco_cp_json=>data->from_string( iv_string = lv_results )->apply(
            VALUE #( ( xco_cp_json=>transformation->boolean_to_abap_bool ) )
        )->write_to( ia_data = REF #( ls_data ) ).

        lv_fail = abap_false.

      CATCH cx_root INTO FINAL(lx_root).
        out->write( lx_root->get_text( ) ).
        lv_fail = abap_true.
    ENDTRY.

    out->write( '-------------------------' ).
    out->write( 'data' ).
    out->write( lv_results ).
    out->write( '-------------------------' ).
    out->write( 'status' ).
    out->write( lv_status ).
  ENDMETHOD.


  METHOD if_rap_query_provider~select.
  ENDMETHOD.


  METHOD post_je.
    DATA lv_fail TYPE abap_boolean VALUE abap_false.

    DATA(lv_time) = |{ xco_cp=>sy->date( )->year }-{ xco_cp=>sy->date( )->month }-{ xco_cp=>sy->date( )->day }| &
                    |T{ xco_cp=>sy->time( xco_cp_time=>time_zone->user )->hour }:| &
                    |{ xco_cp=>sy->time( xco_cp_time=>time_zone->user )->minute }:| &
                    |{ xco_cp=>sy->time( xco_cp_time=>time_zone->user )->second }.1234567Z|.

    DATA(lv_uuid) = xco_cp=>uuid( )->value. " https://software-heroes.com/en/blog/abap-xco-unique-id-en

    TRY.

        FINAL(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
                                    comm_scenario  = 'Z_API_POST_JE'
                                    service_id     = 'Z_API_POST_JE_REST'
                                    comm_system_id = 'POST_JE' ).

        FINAL(lo_http_client) = cl_web_http_client_manager=>create_by_http_destination(
                                    i_destination = lo_destination ).

        FINAL(lo_request) = lo_http_client->get_http_request( ).

        lo_request->set_content_type( content_type = 'application/xml' ).

        lo_request->append_text(
            |<JournalEntryBulkCreateRequest>| &
            |  <MessageHeader>| &
            |      <ID>{ lv_uuid }</ID>| &
            |      <CreationDateTime>{ lv_time }</CreationDateTime>| &
            |  </MessageHeader>| &
            |  <JournalEntryCreateRequest>| &
            |      <MessageHeader>| &
            |          <ID>{ lv_uuid }</ID>| &
            |          <CreationDateTime>{ lv_time }</CreationDateTime>| &
            |      </MessageHeader>| &
            |      <JournalEntry>| &
            |          <OriginalReferenceDocumentType>{ is_header-OriginalReferenceDocumentType }</OriginalReferenceDocumentType>| &
            |          <OriginalReferenceDocument/>| &
            |          <OriginalReferenceDocumentLogicalSystem/>| &
            |          <BusinessTransactionType>{ is_header-BusinessTransactionType }</BusinessTransactionType>| &
            |          <AccountingDocumentType>{ is_header-AccountingDocumentType }</AccountingDocumentType>| &
            |          <DocumentReferenceID>{ is_header-DocumentReferenceID }</DocumentReferenceID>| &
            |          <DocumentHeaderText>{ is_header-DocumentHeaderText }</DocumentHeaderText>| &
            |          <CreatedByUser>{ is_header-CreatedByUser }</CreatedByUser>| &
            |          <CompanyCode>{ is_header-CompanyCode }</CompanyCode>| &
            |          <DocumentDate>{ is_header-DocumentDate }</DocumentDate>| &
            |          <PostingDate>{ is_header-PostingDate }</PostingDate>| &
            |          <Reference1InDocumentHeader>{ is_header-Reference1InDocumentHeader }</Reference1InDocumentHeader>| &
            |          <Reference2InDocumentHeader>{ is_header-Reference2InDocumentHeader }</Reference2InDocumentHeader>| ).

        LOOP AT it_item ASSIGNING FIELD-SYMBOL(<f_item>).

          lo_request->append_text(
              |          <Item>| &
              |              <ReferenceDocumentItem>{ <f_item>-ReferenceDocumentItem }</ReferenceDocumentItem>| &
              |              <GLAccount>{ <f_item>-GLAccount }</GLAccount>| &
              |              <CompanyCode>{ <f_item>-CompanyCode }</CompanyCode>| &
              |              <AmountInTransactionCurrency currencyCode="USD">{ <f_item>-AmountInTransactionCurrency }</AmountInTransactionCurrency>| &
              |              <DebitCreditCode>{ <f_item>-DebitCreditCode }</DebitCreditCode>| &
              |              <DocumentItemText>{ <f_item>-DocumentItemText }</DocumentItemText>| &
              |              <AccountAssignment>| &
              |                  <CostCenter>{ <f_item>-AccountAssignment-costcenter }</CostCenter>| &
              |                  <ProfitCenter>{ <f_item>-AccountAssignment-profitcenter }</ProfitCenter>| &
              |                  <Segment>{ <f_item>-AccountAssignment-segment }</Segment>| &
              |                  <WBSElement>{ <f_item>-AccountAssignment-wbselement }</WBSElement>| &
              |                  <FunctionalArea>{ <f_item>-AccountAssignment-functionalarea }</FunctionalArea>| &
              |                  <AccountAssignmentType>{ <f_item>-AccountAssignment-accountassignmenttype }</AccountAssignmentType>| &
              |                  <Fund>{ <f_item>-AccountAssignment-fund }</Fund>| &
              |                  <Grant>{ <f_item>-AccountAssignment-grantid }</Grant>| &
              |                  <SubProject>{ <f_item>-AccountAssignment-subproject }</SubProject>| &
              |                  <SubBudgetCategory>{ <f_item>-AccountAssignment-subbudgetcategory }</SubBudgetCategory>| &
              |                  <BudgetCategory>{ <f_item>-AccountAssignment-budgetcategory }</BudgetCategory>| &
              |              </AccountAssignment>| &
              |          </Item>| ).

        ENDLOOP.

        lo_request->append_text( |      </JournalEntry>| &
                                 |  </JournalEntryCreateRequest>| &
                                 |</JournalEntryBulkCreateRequest>| ).

        FINAL(lo_response) = lo_http_client->execute( i_method = if_web_http_client=>get ).
        FINAL(lv_results) = lo_response->get_text( ).
        FINAL(lv_status) = lo_response->get_status( ).

        IF     lv_status-code <> 200
           AND lv_status-code <> 201
           AND lv_status-code <> 204.
          lv_fail = abap_true.

          APPEND VALUE #( note         = lv_results
                          severitycode = lv_status-code
                          typeid       = |E|  ) TO it_data-log-item.

        ENDIF.

      CATCH cx_root INTO FINAL(lx_exception).
        lv_fail = abap_true.
        APPEND VALUE #( note   = lx_exception->get_text( )
                        typeid = |E|  ) TO it_data-log-item.

    ENDTRY.

    IF lv_fail = abap_true.
      RETURN.
    ENDIF.

    TRY.

        xco_cp_json=>data->from_string( iv_string = lv_results )->apply(
            VALUE #( ( xco_cp_json=>transformation->boolean_to_abap_bool ) )
        )->write_to( ia_data = REF #( it_data ) ).

        DELETE it_data-log-item WHERE TypeID = 'ADD'. " Integration Flow: https://rcuh-integration-dev.integrationsuite.cfapps.us10-002.hana.ondemand.com/shell/design/contentpackage/TRYOUTDUNG/integrationflows/Test_SOAP

        IF    it_data-journalentrycreateconfirmation-AccountingDocument IS INITIAL
           OR it_data-journalentrycreateconfirmation-AccountingDocument  = '0000000000'.

          lv_fail = abap_true.
          LOOP AT it_data-log-item ASSIGNING FIELD-SYMBOL(<f_log>).
            <f_log>-typeid = `E`.
          ENDLOOP.

        ELSE.
          LOOP AT it_data-log-item ASSIGNING <f_log>.
            <f_log>-typeid = `S`.
          ENDLOOP.
          lv_fail = abap_false.
        ENDIF.

      CATCH cx_root INTO FINAL(lx_root).

        APPEND VALUE #( note   = lx_root->get_text( )
                        typeid = |E|  ) TO it_data-log-item.

        lv_fail = abap_true.
    ENDTRY.
  ENDMETHOD.


  METHOD read_grant.

    TRY.

        FINAL(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
                                    comm_scenario  = 'Z_API_POST_JE'
                                    service_id     = 'Z_API_READ_GRANT_REST'
                                    comm_system_id = 'POST_JE' ).

        FINAL(lo_http_client) = cl_web_http_client_manager=>create_by_http_destination(
                                    i_destination = lo_destination ).

        FINAL(lo_request) = lo_http_client->get_http_request( ).

        lo_request->set_form_field( i_name  = 'Grant_ID'
                                    i_value = is_filter ).


        FINAL(lo_response) = lo_http_client->execute( i_method = if_web_http_client=>get ).
        FINAL(lv_results) = lo_response->get_text( ).
        FINAL(lv_status) = lo_response->get_status( ).


        IF     lv_status-code <> 200
           AND lv_status-code <> 201
           AND lv_status-code <> 204.

          iv_fail = abap_true.
          iv_code = lv_status-code.
          iv_msg  = lv_results.

        ENDIF.

      CATCH cx_root INTO FINAL(lx_exception).

        iv_fail = abap_true.
        iv_code = lv_status-code.
        iv_msg  = lx_exception->get_text( ).

    ENDTRY.

    IF iv_fail = abap_true.
      RETURN.
    ENDIF.

    TRY.
        "https://rcuh-integration-dev.integrationsuite.cfapps.us10-002.hana.ondemand.com/shell/design/contentpackage/TRYOUTDUNG/integrationflows/Read_Grants_MD
        xco_cp_json=>data->from_string( iv_string = lv_results )->apply(
            VALUE #( ( xco_cp_json=>transformation->boolean_to_abap_bool ) )
        )->write_to( ia_data = REF #( it_data ) ).

        iv_fail = abap_false.
        iv_msg = |Success|.

      CATCH cx_root INTO FINAL(lx_root).
        iv_fail = abap_true.
        iv_msg = lx_root->get_text( ).
    ENDTRY.
  ENDMETHOD.


  METHOD read_pdf_01.

    CLEAR: it_data,
           iv_fail.
    TRY.

        FINAL(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
                                    comm_scenario  = 'Z_API_POST_JE'
                                    service_id     = 'Z_READ_PDF_FILE_REST'
                                    comm_system_id = 'POST_JE' ).

        FINAL(lo_http_client) = cl_web_http_client_manager=>create_by_http_destination(
                                    i_destination = lo_destination ).

        FINAL(lo_request) = lo_http_client->get_http_request( ).

        lo_request->set_form_field( i_name  = 'FileName'
                                    i_value = is_fname ).
        lo_request->set_text( is_data ).

        FINAL(lo_response) = lo_http_client->execute( i_method = if_web_http_client=>get ).
        FINAL(lv_results) = lo_response->get_text( ).
        FINAL(lv_status) = lo_response->get_status( ).

        IF     lv_status-code <> 200
           AND lv_status-code <> 201
           AND lv_status-code <> 204.

          iv_fail = abap_true.
          iv_code = lv_status-code.
          iv_msg  = lv_results.

        ENDIF.

      CATCH cx_root INTO FINAL(lx_exception).

        iv_fail = abap_true.
        iv_code = lv_status-code.
        iv_msg  = lx_exception->get_text( ).

    ENDTRY.

    IF iv_fail = abap_true.
      RETURN.
    ENDIF.

    TRY.
        " Integration Flow: https://rcuh-integration-dev.integrationsuite.cfapps.us10-002.hana.ondemand.com/shell/design/contentpackage/TRYOUTDUNG/integrationflows/Read_PDF_FILE
        xco_cp_json=>data->from_string( iv_string = lv_results )->apply(
            VALUE #( ( xco_cp_json=>transformation->boolean_to_abap_bool ) )
        )->write_to( ia_data = REF #( it_data ) ).

        iv_fail = abap_false.
        iv_msg = |Success|.

      CATCH cx_root INTO FINAL(lx_root).
        iv_fail = abap_true.
        iv_msg = lx_root->get_text( ).
    ENDTRY.
  ENDMETHOD.


  METHOD read_sponscls.
    TRY.

        FINAL(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
                                    comm_scenario  = 'Z_API_POST_JE'
                                    service_id     = 'Z_API_READ_SPONSCLS_REST'
                                    comm_system_id = 'POST_JE' ).

        FINAL(lo_http_client) = cl_web_http_client_manager=>create_by_http_destination(
                                    i_destination = lo_destination ).

        FINAL(lo_request) = lo_http_client->get_http_request( ).

        lo_request->set_form_field( i_name  = 'Grant_ID'
                                    i_value = is_filter ).


        FINAL(lo_response) = lo_http_client->execute( i_method = if_web_http_client=>get ).
        FINAL(lv_results) = lo_response->get_text( ).
        FINAL(lv_status) = lo_response->get_status( ).


        IF     lv_status-code <> 200
           AND lv_status-code <> 201
           AND lv_status-code <> 204.

          iv_fail = abap_true.
          iv_code = lv_status-code.
          iv_msg  = lv_results.

        ENDIF.

      CATCH cx_root INTO FINAL(lx_exception).

        iv_fail = abap_true.
        iv_code = lv_status-code.
        iv_msg  = lx_exception->get_text( ).

    ENDTRY.

    IF iv_fail = abap_true.
      RETURN.
    ENDIF.

    TRY.
        "https://rcuh-integration-dev.integrationsuite.cfapps.us10-002.hana.ondemand.com/shell/design/contentpackage/TRYOUTDUNG/integrationflows/Read_GrantSponsoredClassesLink
        xco_cp_json=>data->from_string( iv_string = lv_results )->apply(
            VALUE #( ( xco_cp_json=>transformation->boolean_to_abap_bool ) )
        )->write_to( ia_data = REF #( it_data ) ).

        iv_fail = abap_false.
        iv_msg = |Success|.

      CATCH cx_root INTO FINAL(lx_root).
        iv_fail = abap_true.
        iv_msg = lx_root->get_text( ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
