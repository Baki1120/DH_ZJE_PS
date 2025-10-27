@Metadata.allowExtensions: true
@EndUserText.label: 'Background Job'
@AccessControl.authorizationCheck: #CHECK
define root view entity ZC_TB_JE_BG_PS
  provider contract transactional_query
  as projection on ZR_TB_JE_BG_PS
{
  key UuidBg,
  Name,
  UuidH,
  Bukrs,
  Belnr,
  Gjahr,
  Status,
  Msg,
  CreatedBy,
  CreatedAt,
  LocalLastChangedBy,
  LocalLastChangedAt,
  LastChangedAt
  
}
