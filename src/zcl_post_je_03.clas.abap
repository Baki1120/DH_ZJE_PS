CLASS zcl_post_je_03 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_badi_interface .
    INTERFACES if_badi_ciap_fi .
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_POST_JE_03 IMPLEMENTATION.


  METHOD if_badi_ciap_fi~modify_fi_document_item.
    IF  is_accit IS NOT INITIAL.
    ENDIF.
  ENDMETHOD.


  METHOD if_badi_ciap_fi~modify_fi_doc_item_reversal.
  ENDMETHOD.
ENDCLASS.
