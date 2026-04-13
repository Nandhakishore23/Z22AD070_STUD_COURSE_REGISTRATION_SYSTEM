*"* use this source file for the definition and implementation of
*"* local helper classes, interface definitions and type
*"* declarations

" ======================================================================
" 1. LOCAL TRANSACTIONAL BUFFER (To hold data before saving)
" ======================================================================
CLASS lcl_buffer DEFINITION.
  PUBLIC SECTION.
    CLASS-DATA:
      mt_header_create TYPE TABLE OF z22ad070_regh,
      mt_header_update TYPE TABLE OF z22ad070_regh,
      mt_header_delete TYPE TABLE OF z22ad070_regh,

      mt_item_create   TYPE TABLE OF z22ad070_regi,
      mt_item_update   TYPE TABLE OF z22ad070_regi,
      mt_item_delete   TYPE TABLE OF z22ad070_regi.
ENDCLASS.

" ======================================================================
" 2. HEADER HANDLER CLASS
" ======================================================================
CLASS lhc_Header DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Header RESULT result.

    METHODS create FOR MODIFY
      IMPORTING entities FOR CREATE Header.

    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE Header.

    METHODS delete FOR MODIFY
      IMPORTING keys FOR DELETE Header.

    METHODS read FOR READ
      IMPORTING keys FOR READ Header RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK Header.

    METHODS rba_Items FOR READ
      IMPORTING keys_rba FOR READ Header\_Items FULL result_requested RESULT result LINK association_links.

    METHODS cba_Items FOR MODIFY
      IMPORTING entities_cba FOR CREATE Header\_Items.

ENDCLASS.

CLASS lhc_Header IMPLEMENTATION.

  METHOD get_instance_authorizations.
    " Mock authorization - allow everything for now
  ENDMETHOD.

  METHOD create.
    DATA ls_header TYPE z22ad070_regh.

    LOOP AT entities INTO DATA(ls_entity).
      " 1. Generate a new UUID for the Header Key
      TRY.
          ls_header-reg_id = cl_system_uuid=>create_uuid_x16_static( ).
        CATCH cx_uuid_error.
          CONTINUE.
      ENDTRY.

      " 2. Map frontend data to database table structure
      ls_header-student_id   = ls_entity-StudentId.
      ls_header-student_name = ls_entity-StudentName.
      ls_header-semester     = ls_entity-Semester.
      ls_header-status       = 'Registered'. " Default status

      GET TIME STAMP FIELD ls_header-created_at.
      ls_header-created_by = sy-uname.

      " 3. Append to our creation buffer
      APPEND ls_header TO lcl_buffer=>mt_header_create.

      " 4. Tell the RAP framework the mapping was successful
      INSERT VALUE #( %cid = ls_entity-%cid  RegId = ls_header-reg_id ) INTO TABLE mapped-header.
    ENDLOOP.
  ENDMETHOD.

  METHOD update.
    DATA ls_header TYPE z22ad070_regh.

    LOOP AT entities INTO DATA(ls_entity).
      " Select existing data
      SELECT SINGLE * FROM z22ad070_regh WHERE reg_id = @ls_entity-RegId INTO @ls_header.

      " Update fields only if they were changed on the UI (%control)
      IF ls_entity-%control-StudentId = if_abap_behv=>mk-on.
        ls_header-student_id = ls_entity-StudentId.
      ENDIF.
      IF ls_entity-%control-StudentName = if_abap_behv=>mk-on.
        ls_header-student_name = ls_entity-StudentName.
      ENDIF.
      IF ls_entity-%control-Semester = if_abap_behv=>mk-on.
        ls_header-semester = ls_entity-Semester.
      ENDIF.
      IF ls_entity-%control-Status = if_abap_behv=>mk-on.
        ls_header-status = ls_entity-Status.
      ENDIF.

      GET TIME STAMP FIELD ls_header-last_changed_at.
      ls_header-last_changed_by = sy-uname.

      APPEND ls_header TO lcl_buffer=>mt_header_update.
    ENDLOOP.
  ENDMETHOD.

  METHOD delete.
    DATA ls_header TYPE z22ad070_regh.
    LOOP AT keys INTO DATA(ls_key).
      ls_header-reg_id = ls_key-RegId.
      APPEND ls_header TO lcl_buffer=>mt_header_delete.
    ENDLOOP.
  ENDMETHOD.

  METHOD read.
    " Read data from DB to display on UI
    SELECT * FROM z22ad070_regh
      FOR ALL ENTRIES IN @keys
      WHERE reg_id = @keys-RegId
      INTO TABLE @DATA(lt_header).

    LOOP AT lt_header INTO DATA(ls_header).
      INSERT VALUE #(
        RegId       = ls_header-reg_id
        StudentId   = ls_header-student_id
        StudentName = ls_header-student_name
        Semester    = ls_header-semester
        Status      = ls_header-status ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD lock.
    " Typically you implement enqueue/dequeue locks here. Left empty for simplicity.
  ENDMETHOD.

  METHOD rba_Items.
    " Read By Association: Find items for a header
  ENDMETHOD.

  METHOD cba_Items.
    " Create By Association: Create Items linked to a Header
    DATA ls_item TYPE z22ad070_regi.

    LOOP AT entities_cba INTO DATA(ls_cba).
      LOOP AT ls_cba-%target INTO DATA(ls_target).
        TRY.
            ls_item-item_id = cl_system_uuid=>create_uuid_x16_static( ).
          CATCH cx_uuid_error.
        ENDTRY.

        ls_item-reg_id      = ls_cba-RegId. " Link to parent header
        ls_item-course_code = ls_target-CourseCode.
        ls_item-course_name = ls_target-CourseName.
        ls_item-credits     = ls_target-Credits.

        APPEND ls_item TO lcl_buffer=>mt_item_create.

        " CORRECTED: We only map the Item's Primary Key (ItemId) to the CID
        INSERT VALUE #( %cid = ls_target-%cid ItemId = ls_item-item_id ) INTO TABLE mapped-item.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

" ======================================================================
" 3. ITEM HANDLER CLASS
" ======================================================================
CLASS lhc_Item DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE Item.

    METHODS delete FOR MODIFY
      IMPORTING keys FOR DELETE Item.

    METHODS read FOR READ
      IMPORTING keys FOR READ Item RESULT result.

    METHODS rba_Header FOR READ
      IMPORTING keys_rba FOR READ Item\_Header FULL result_requested RESULT result LINK association_links.

ENDCLASS.

CLASS lhc_Item IMPLEMENTATION.

  METHOD update.
     " Similar logic to Header Update
  ENDMETHOD.

  METHOD delete.
    DATA ls_item TYPE z22ad070_regi.
    LOOP AT keys INTO DATA(ls_key).
      ls_item-item_id = ls_key-ItemId.
      APPEND ls_item TO lcl_buffer=>mt_item_delete.
    ENDLOOP.
  ENDMETHOD.

  METHOD read.
  ENDMETHOD.

  METHOD rba_Header.
  ENDMETHOD.

ENDCLASS.

" ======================================================================
" 4. SAVER CLASS (Where the actual Database Commit happens)
" ======================================================================
CLASS lsc_ZI_22AD070_REGH DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.

    METHODS finalize REDEFINITION.
    METHODS check_before_save REDEFINITION.
    METHODS save REDEFINITION.
    METHODS cleanup REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.

ENDCLASS.

CLASS lsc_ZI_22AD070_REGH IMPLEMENTATION.

  METHOD finalize.
  ENDMETHOD.

  METHOD check_before_save.
  ENDMETHOD.

  METHOD save.
    " 1. Insert New Headers
    IF lcl_buffer=>mt_header_create IS NOT INITIAL.
      INSERT z22ad070_regh FROM TABLE @lcl_buffer=>mt_header_create.
    ENDIF.

    " 2. Update Existing Headers
    IF lcl_buffer=>mt_header_update IS NOT INITIAL.
      UPDATE z22ad070_regh FROM TABLE @lcl_buffer=>mt_header_update.
    ENDIF.

    " 3. Delete Headers
    IF lcl_buffer=>mt_header_delete IS NOT INITIAL.
      DELETE z22ad070_regh FROM TABLE @lcl_buffer=>mt_header_delete.
    ENDIF.

    " 4. Insert New Items
    IF lcl_buffer=>mt_item_create IS NOT INITIAL.
      INSERT z22ad070_regi FROM TABLE @lcl_buffer=>mt_item_create.
    ENDIF.

    " 5. Delete Items
    IF lcl_buffer=>mt_item_delete IS NOT INITIAL.
      DELETE z22ad070_regi FROM TABLE @lcl_buffer=>mt_item_delete.
    ENDIF.
  ENDMETHOD.

  METHOD cleanup.
    " Clear the buffer after saving so old data doesn't accidentally save again
    CLEAR: lcl_buffer=>mt_header_create,
           lcl_buffer=>mt_header_update,
           lcl_buffer=>mt_header_delete,
           lcl_buffer=>mt_item_create,
           lcl_buffer=>mt_item_update,
           lcl_buffer=>mt_item_delete.
  ENDMETHOD.

  METHOD cleanup_finalize.
  ENDMETHOD.

ENDCLASS.
