CLASS zbgpfcl_calc_exc_rate DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES if_serializable_object.
    INTERFACES if_bgmc_operation.
    INTERFACES if_bgmc_op_single_tx_uncontr.
    INTERFACES if_bgmc_op_single.

    TYPES: BEGIN OF ts_rap_bo_entity_key,
             uuid TYPE sysuuid_x16,
           END OF ts_rap_bo_entity_key.

    CLASS-METHODS run_via_bgpf
      IMPORTING i_rap_bo_entity_key             TYPE ts_rap_bo_entity_key
      RETURNING VALUE(r_process_monitor_string) TYPE string
      RAISING   cx_bgmc.

    CLASS-METHODS run_via_bgpf_tx_uncontrolled
      IMPORTING i_rap_bo_entity_key             TYPE   ts_rap_bo_entity_key
      RETURNING VALUE(r_process_monitor_string) TYPE string
      RAISING   cx_bgmc.

    METHODS constructor
      IMPORTING i_rap_bo_entity_key TYPE ts_rap_bo_entity_key.

    CONSTANTS :
      BEGIN OF bgpf_state,
        unknown         TYPE int1 VALUE IS INITIAL,
        erroneous       TYPE int1 VALUE 1,
        new             TYPE int1 VALUE 2,
        running         TYPE int1 VALUE 3,
        successful      TYPE int1 VALUE 4,
        started_from_bo TYPE int1 VALUE 9,
      END OF bgpf_state.

  PROTECTED SECTION.
  PRIVATE SECTION.
    DATA header_uuid TYPE ts_rap_bo_entity_key-uuid.
    CONSTANTS wait_time_in_seconds TYPE i VALUE 5.



ENDCLASS.



CLASS ZBGPFCL_CALC_EXC_RATE IMPLEMENTATION.


  METHOD constructor.
    header_uuid = i_rap_bo_entity_key-uuid.
  ENDMETHOD.


  METHOD if_bgmc_op_single_tx_uncontr~execute.
    "implement if uncontrolled behavior is needed, e.g. commit work statements
  ENDMETHOD.


  METHOD if_bgmc_op_single~execute.
    DATA update      TYPE TABLE FOR UPDATE zr_upl_je_ps\\JournalEntryHeader.
    DATA update_line TYPE STRUCTURE FOR UPDATE zr_upl_je_ps\\JournalEntryHeader.

    WAIT UP TO wait_time_in_seconds SECONDS.

    READ ENTITIES OF zr_upl_je_ps
         ENTITY JournalEntryHeader
         ALL FIELDS
         WITH VALUE #( ( %is_draft  = if_abap_behv=>mk-off
                         %key-uuidh = header_uuid ) )
         RESULT DATA(entities)
         FAILED DATA(failed).

    IF entities IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT entities INTO DATA(entity).

      update_line-%is_draft = if_abap_behv=>mk-off.
      update_line-uuidh     = entity-uuidh.
      update_line-KursfExt  = entity-KursfExt + 10.
      update_line-Xmwst     = zbgpfcl_calc_exc_rate=>bgpf_state-successful.

      APPEND update_line TO update.

    ENDLOOP.

    MODIFY ENTITIES OF zr_upl_je_ps
           ENTITY JournalEntryHeader
           UPDATE FIELDS ( KursfExt Xmwst )
           WITH update
           REPORTED DATA(reported_ready)
           FAILED DATA(failed_ready).
  ENDMETHOD.


  METHOD run_via_bgpf.
    TRY.
        DATA(process_monitor) = cl_bgmc_process_factory=>get_default( )->create(
                                              )->set_name( |Calculate Exchange Rate|
                                              )->set_operation(
                                                  NEW zbgpfcl_calc_exc_rate( i_rap_bo_entity_key = i_rap_bo_entity_key )
                                              )->save_for_execution( ).

        r_process_monitor_string = process_monitor->to_string( ).

      CATCH cx_bgmc INTO DATA(lx_bgmc).
        r_process_monitor_string = lx_bgmc->get_longtext(  ).
    ENDTRY.
  ENDMETHOD.


  METHOD run_via_bgpf_tx_uncontrolled.
    TRY.
        DATA(process_monitor) = cl_bgmc_process_factory=>get_default( )->create(
                                              )->set_name( |Calculate Exchange Rate|
                                              )->set_operation_tx_uncontrolled(
                                                  NEW zbgpfcl_calc_exc_rate( i_rap_bo_entity_key = i_rap_bo_entity_key )
                                              )->save_for_execution( ).

        r_process_monitor_string = process_monitor->to_string( ).

      CATCH cx_bgmc INTO DATA(lx_bgmc).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
