@AccessControl.authorizationCheck: #NOT_REQUIRED

@EndUserText.label: 'Uploading Journal Entry'

@Metadata.allowExtensions: true

@ObjectModel.semanticKey: [ 'EndUser', 'UuidUpl' ]

@Search.searchable: true

define root view entity ZC_UPL_JE_PS
  provider contract transactional_query
  as projection on ZR_UPL_JE_PS

{
      @Search.defaultSearchElement: true
  key UuidUpl,

      @ObjectModel.text.element: [ 'PersonFullName' ]
      @Search.defaultSearchElement: true
  key EndUser,

  key Cnt,

      Lines,

      @ObjectModel.text.element: [ 'OverallStatusText' ]
      Status,

      Criticality,

      @EndUserText.label: 'Status'
      @Semantics.text: true
      @UI.hidden: true
      _OverallStatus.description as OverallStatusText,

      @EndUserText.label: 'User name'
      @Semantics.text: true
      @UI.hidden: true
      _BusinessUser.FullName     as PersonFullName,

      Attachment,

      Mimetype,

      @Semantics.text: true
      Filename,

      PdfAttachment,

      PdfMimetype,

      @Semantics.text: true
      PdfFilename,

      LocalLastChangedAt,
      /* Associations */
      _JournalEntryHeader     : redirected to composition child ZC_JE_H_PS,
      _JournalEntryAttachment : redirected to composition child ZC_JE_FILES_PS,
      _OverallStatus,
      _BusinessUser
}
