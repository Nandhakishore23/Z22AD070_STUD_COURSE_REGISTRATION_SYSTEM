@EndUserText.label: 'Projection View Item 22AD070'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@Search.searchable: true
@Metadata.allowExtensions: true
define view entity ZC_22AD070_REGI
  as projection on ZI_22AD070_REGI
{
  key ItemId,
  RegId,
  
  @Search.defaultSearchElement: true
  CourseCode,
  
  CourseName,
  Credits,
  LocalLastChangedAt,
  
  /* Associations */
  _Header : redirected to parent ZC_22AD070_REGH
}
