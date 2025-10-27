@Metadata.allowExtensions: true
@EndUserText.label: 'JE Asynchronous Log'
@AccessControl.authorizationCheck: #NOT_REQUIRED
define view entity ZC_JE_IAPI_PS
  as projection on ZR_JE_IAPI_PS
{
  key UuidI,
      UuidH,
      Typeid,
      Severitycode,
      Note,
      CreatedBy,
      CreatedAt,
      LocalLastChangedBy,
      LocalLastChangedAt,
      LastChangedAt,
      _PostJEAsynchronous : redirected to parent ZC_JE_HAPI_PS

}
