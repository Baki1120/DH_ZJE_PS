@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Post JE Asynchronous'
define root view entity ZR_JE_HAPI_PS
  as select from ztb_je_hapi_ps as PostJEAsynchronous
  composition [0..*] of ZR_JE_IAPI_PS as _JournalEntryLog
{
  key PostJEAsynchronous.uuid_h                as UuidH,
      PostJEAsynchronous.referenceid           as Referenceid,
      PostJEAsynchronous.referenceuuid         as Referenceuuid,
      PostJEAsynchronous.accountingdocument    as Accountingdocument,
      PostJEAsynchronous.companycode           as Companycode,
      PostJEAsynchronous.fiscalyear            as Fiscalyear,
      @Semantics.user.createdBy: true
      PostJEAsynchronous.created_by            as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      PostJEAsynchronous.created_at            as CreatedAt,
      @Semantics.user.localInstanceLastChangedBy: true
      PostJEAsynchronous.local_last_changed_by as LocalLastChangedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      PostJEAsynchronous.local_last_changed_at as LocalLastChangedAt,
      @Semantics.systemDateTime.lastChangedAt: true
      PostJEAsynchronous.last_changed_at       as LastChangedAt,
      _JournalEntryLog

}


//{
//    "JournalEntryCreateConfirmation": {
//        "MessageHeader": {
//            "UUID": "0d0c6d65-3642-1fd0-8682-17ac0b2e1df2",
//            "ReferenceID": "SUB_MSG_2025-04-13",
//            "ReferenceUUID": "e02f16fa-2867-4dfd-912b-ced97340107c",
//            "CreationDateTime": "2025-04-13T02:41:03.482237Z"
//        },
//        "JournalEntryCreateConfirmation": {
//            "AccountingDocument": "0000000000",
//            "CompanyCode": "1710",
//            "FiscalYear": "2025"
//        },
//        "Log": {
//            "MaximumLogItemSeverityCode": "3",
//            "Item": [
//                {
//                    "TypeID": "609(RW)",
//                    "SeverityCode": "3",
//                    "Note": "Error in document: BKPFF $ 0M5J2B6",
//                    "WebURI": "http://vhshpcpgci.shp02.cos.s4h.sap.corp:50000/sap/xi/docu_apperror?ID=NA&OBJECT=RW609&LANGUAGE=E&MSGV1=BKPFF&MSGV2=%24&MSGV3=0M5J2B6"
//                },
//                {
//                    "TypeID": "033(RW)",
//                    "SeverityCode": "3",
//                    "Note": "Accounting Interface: Balance in Transaction Currency                 1,000.00- (USD)",
//                    "WebURI": "http://vhshpcpgci.shp02.cos.s4h.sap.corp:50000/sap/xi/docu_apperror?ID=NA&OBJECT=RW033&LANGUAGE=E&MSGV1=%20%20%20%20%20%20%20%20%20%20%20%20%20%20%20%201%2c000.00-&MSGV2=USD"
//                }
//            ]
//        }
//    }
//}
