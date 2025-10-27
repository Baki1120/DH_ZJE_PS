CLASS zcl_post_je_01 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_badi_interface .
    INTERFACES if_ace_document_schma_badi_cld .
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_POST_JE_01 IMPLEMENTATION.


  METHOD if_ace_document_schma_badi_cld~change_journl_entry_line_items.

    IF it_line_item_orig IS NOT INITIAL.
    ENDIF.

  ENDMETHOD.
ENDCLASS.
