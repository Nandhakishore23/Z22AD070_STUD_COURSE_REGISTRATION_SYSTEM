@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Interface View Item 22AD070'
define view entity ZI_22AD070_REGI 
  as select from z22ad070_regi
  association to parent ZI_22AD070_REGH as _Header on $projection.RegId = _Header.RegId
{
  key item_id as ItemId,
  reg_id as RegId,
  course_code as CourseCode,
  course_name as CourseName,
  credits as Credits,
  
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  local_last_changed_at as LocalLastChangedAt,
  
  /* Associations */
  _Header
}
