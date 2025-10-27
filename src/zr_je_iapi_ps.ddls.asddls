@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'JE Asynchronous Log'
define view entity ZR_JE_IAPI_PS
  as select from ztb_je_iapi_ps as JEAsynchronousLog
  association to parent ZR_JE_HAPI_PS as _PostJEAsynchronous on $projection.UuidH = _PostJEAsynchronous.UuidH
{

  key JEAsynchronousLog.uuid_i                as UuidI,
      JEAsynchronousLog.uuid_h                as UuidH,
      JEAsynchronousLog.typeid                as Typeid,
      JEAsynchronousLog.severitycode          as Severitycode,
      JEAsynchronousLog.note                  as Note,
      @Semantics.user.createdBy: true
      JEAsynchronousLog.created_by            as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      JEAsynchronousLog.created_at            as CreatedAt,
      @Semantics.user.localInstanceLastChangedBy: true
      JEAsynchronousLog.local_last_changed_by as LocalLastChangedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      JEAsynchronousLog.local_last_changed_at as LocalLastChangedAt,
      @Semantics.systemDateTime.lastChangedAt: true
      JEAsynchronousLog.last_changed_at       as LastChangedAt,
      _PostJEAsynchronous

}
