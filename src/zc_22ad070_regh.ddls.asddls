@EndUserText.label: 'Projection View Header 22AD070'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Search.searchable: true
@Metadata.allowExtensions: true
define root view entity ZC_22AD070_REGH
  provider contract transactional_query
  as projection on ZI_22AD070_REGH
{
  key RegId,
  
  @Search.defaultSearchElement: true
  StudentId,
  
  @Search.defaultSearchElement: true
  StudentName,
  
  Semester,
  Status,
  CreatedBy,
  CreatedAt,
  LastChangedBy,
  LastChangedAt,
  LocalLastChangedAt,
  
  /* Associations */
  _Items : redirected to composition child ZC_22AD070_REGI
}
