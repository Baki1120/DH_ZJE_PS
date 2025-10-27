@Metadata.allowExtensions: true
@EndUserText.label: 'Post JE Asynchronous'
@AccessControl.authorizationCheck: #NOT_REQUIRED
define root view entity ZC_JE_HAPI_PS
  provider contract transactional_query
  as projection on ZR_JE_HAPI_PS
{
  key UuidH,
      Referenceid,
      Referenceuuid,
      Accountingdocument,
      Companycode,
      Fiscalyear,
      CreatedBy,
      CreatedAt,
      LocalLastChangedBy,
      LocalLastChangedAt,
      LastChangedAt,
      _JournalEntryLog : redirected to composition child ZC_JE_IAPI_PS

}
