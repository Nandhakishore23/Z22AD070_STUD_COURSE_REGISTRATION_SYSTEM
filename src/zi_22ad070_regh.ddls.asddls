@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Interface View Header 22AD070'
define root view entity ZI_22AD070_REGH 
  as select from z22ad070_regh
  composition [0..*] of ZI_22AD070_REGI as _Items
{
  key reg_id as RegId,
  student_id as StudentId,
  student_name as StudentName,
  semester as Semester,
  status as Status,
  
  @Semantics.user.createdBy: true
  created_by as CreatedBy,
  @Semantics.systemDateTime.createdAt: true
  created_at as CreatedAt,
  @Semantics.user.localInstanceLastChangedBy: true
  last_changed_by as LastChangedBy,
  @Semantics.systemDateTime.localInstanceLastChangedAt: true
  last_changed_at as LastChangedAt,
  @Semantics.systemDateTime.lastChangedAt: true
  local_last_changed_at as LocalLastChangedAt,
  
  /* Associations */
  _Items
}
