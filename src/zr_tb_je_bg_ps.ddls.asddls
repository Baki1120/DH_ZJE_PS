@AccessControl.authorizationCheck: #CHECK
@Metadata.allowExtensions: true
@EndUserText.label: 'Background Job'
define root view entity ZR_TB_JE_BG_PS
  as select from ztb_je_bg_ps as JournalEntryBackgroundJob
{
  key uuid_bg               as UuidBg,
      name                  as Name,
      uuid_h                as UuidH,
      bukrs                 as Bukrs,
      belnr                 as Belnr,
      gjahr                 as Gjahr,
      status                as Status,
      msg                   as Msg,
      @Semantics.user.createdBy: true
      created_by            as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at            as CreatedAt,
      @Semantics.user.localInstanceLastChangedBy: true
      local_last_changed_by as LocalLastChangedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at       as LastChangedAt

}
