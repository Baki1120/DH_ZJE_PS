CLASS zcl_call_glmapping_ps DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
    INTERFACES if_rap_query_provider.
ENDCLASS.



CLASS ZCL_CALL_GLMAPPING_PS IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.

    DATA:
      lt_business_data TYPE TABLE OF zsc_gl_mapping=>tys_yy_1_gl_mappingtype,
      lo_http_client   TYPE REF TO if_web_http_client,
      lo_client_proxy  TYPE REF TO /iwbep/if_cp_client_proxy,
      lo_request       TYPE REF TO /iwbep/if_cp_request_read_list,
      lo_response      TYPE REF TO /iwbep/if_cp_response_read_lst.

*DATA:
* lo_filter_factory   TYPE REF TO /iwbep/if_cp_filter_factory,
* lo_filter_node_1    TYPE REF TO /iwbep/if_cp_filter_node,
* lo_filter_node_2    TYPE REF TO /iwbep/if_cp_filter_node,
* lo_filter_node_root TYPE REF TO /iwbep/if_cp_filter_node,
* lt_range_SAP_UUID TYPE RANGE OF sysuuid_x16,
* lt_range_RCUHFLAG TYPE RANGE OF <element_name>.




    TRY.
        " Create http client
*        FINAL(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
*                                    comm_scenario  = 'YY1_GL_MAPPING'   " Communication Scenario
*                                    comm_system_id = '0M5J2B6'            " Communication System
*                                    service_id     = 'YY1_GL_MAPPING_OB_REST' ). " Outbound Service id

        FINAL(lo_destination) = cl_http_destination_provider=>create_by_comm_arrangement(
                                    comm_scenario  = 'YY1_GL_MAPPING'   " Communication Scenario
                                    comm_system_id = '0M5J2B6'            " Communication System
                                    service_id     = 'YY1_CONSUMPTIOMODEL_REST' ). " Outbound Service id

        " PRE-FIX of URI (entity name)
*        DATA(lv_prefix) = |/sap/opu/odata/sap/YY1_GL_MAPPING_CDS/YY1_GL_MAPPING/| .
*        DATA(lv_id) =''.
*        DATA(lv_subfix) = |?$format=json|.
*        CONCATENATE lv_prefix lv_id lv_subfix  INTO  DATA(lv_service_relarative_url) .
*        " lv_service_relarative_url = lv_prefix.
*        DATA(lo_http_client) = cl_web_http_client_manager=>create_by_http_destination( lo_destination ).
*        lo_http_client->get_http_request( )->set_uri_path(  i_uri_path =  lv_service_relarative_url ).
*        DATA(lo_response) = lo_http_client->execute( i_method = if_web_http_client=>get ).
*        DATA(lv_status) = lo_response->get_text(  ).
*        out->write( lv_status ).

        lo_http_client = cl_web_http_client_manager=>create_by_http_destination( lo_destination ).



        lo_client_proxy = /iwbep/cl_cp_factory_remote=>create_v2_remote_proxy(
          EXPORTING
             is_proxy_model_key       = VALUE #( repository_id       = 'DEFAULT'
                                                 proxy_model_id      = 'Z_GLMAPPING_001'
                                                 proxy_model_version = '0001' )
            io_http_client             = lo_http_client
            iv_relative_service_root   = '/sap/opu/odata/sap/YY1_GL_MAPPING_CDS' ).

        ASSERT lo_http_client IS BOUND.


        " Navigate to the resource and create a request for the read operation
        lo_request = lo_client_proxy->create_resource_for_entity_set( 'YY_1_GL_MAPPING' )->create_request_for_read( ).

        "lo_request->set_top( 50 )->set_skip( 0 ).

        " Execute the request and retrieve the business data
        lo_response = lo_request->execute( ).
        lo_response->get_business_data( IMPORTING et_business_data = lt_business_data ).

      CATCH /iwbep/cx_cp_remote INTO FINAL(lx_remote).
        out->write( lx_remote->get_text( ) ).
      CATCH /iwbep/cx_gateway INTO FINAL(lx_gateway).
        out->write( lx_gateway->get_text( ) ).
      CATCH cx_web_http_client_error INTO FINAL(lx_web_http_client_error).
        out->write( lx_web_http_client_error->get_text( ) ).


    ENDTRY.

    IF NOT lt_business_data IS INITIAL.
      out->write( lt_business_data ).
    ENDIF.
  ENDMETHOD.


  METHOD if_rap_query_provider~select.
  ENDMETHOD.
ENDCLASS.
