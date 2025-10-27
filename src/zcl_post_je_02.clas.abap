CLASS zcl_post_je_02 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    INTERFACES if_badi_interface .
    INTERFACES if_ex_j1ig_intf_jv .
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_POST_JE_02 IMPLEMENTATION.


  METHOD if_ex_j1ig_intf_jv~fill_bapi_extension_for_jv.

    IF im_process_type IS NOT INITIAL.
    ENDIF.

  ENDMETHOD.
ENDCLASS.
