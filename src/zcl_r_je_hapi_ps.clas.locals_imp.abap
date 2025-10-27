CLASS lhc_zr_je_hapi_ps DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
              IMPORTING
                 REQUEST requested_authorizations FOR PostJEAsynchronous
              RESULT result.
ENDCLASS.


CLASS lhc_zr_je_hapi_ps IMPLEMENTATION.
  METHOD get_global_authorizations.
  ENDMETHOD.
ENDCLASS.
