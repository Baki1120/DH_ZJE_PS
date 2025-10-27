@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Journal Entry Attachment'
@Metadata.allowExtensions: true
@Search.searchable: true

define view entity ZC_JE_FILES_PS
  as projection on ZR_JE_FILES_PS

{
      @Search.defaultSearchElement: true
  key UuidFiles,
      Attachment,
      Mimetype,
      @Semantics.text: true
      Filename,
      UuidUpl,
      EndUser,
      Cnt,
      LastChangedAt,
      LocalLastChangedAt,
      //      CreatedBy,
      //      CreatedAt,
      //      LocalLastChangedBy,
      //      LocalLastChangedAt,
      //      LastChangedAt,
      /* Associations */
      _File : redirected to parent ZC_UPL_JE_PS
}
