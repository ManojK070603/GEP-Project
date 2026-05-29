from marshmallow import Schema, fields, validate
from marshmallow.fields import UUID


class CreateGepLeadSchema(Schema):
    """Schema for submitting GEP lead (from QR form)."""
    name = fields.Str(required=True, validate=validate.Length(min=2, max=100))
    mobile = fields.Str(required=True, validate=validate.Length(min=7, max=20))
    email = fields.Email(required=False, allow_none=True)
    gep_details = fields.Dict(required=False, allow_none=True)


class CreateStudentLeadSchema(Schema):
    """Schema for submitting Student lead (from QR form)."""
    name = fields.Str(required=True, validate=validate.Length(min=2, max=100))
    mobile = fields.Str(required=True, validate=validate.Length(min=7, max=20))
    email = fields.Email(required=False, allow_none=True)
    student_details = fields.Dict(required=False, allow_none=True)


# PHASE 2: JWT-authenticated lead creation schemas
class CreateLeadSchema(Schema):
    """Schema for creating leads via JWT-authenticated API."""
    lead_type = fields.Str(required=False, allow_none=True, validate=validate.OneOf(['GEP', 'STUDENT']))
    leadType = fields.Str(required=False, allow_none=True, validate=validate.OneOf(['GEP', 'STUDENT']))
    name = fields.Str(required=True, validate=validate.Length(min=2, max=100))
    email = fields.Email(required=False, allow_none=True)
    mobile = fields.Str(required=False, allow_none=True, validate=validate.Length(min=7, max=20))
    phone = fields.Str(required=False, allow_none=True, validate=validate.Length(min=7, max=20))
    
    # GEP specific fields
    current_occupation = fields.Str(required=False, allow_none=True)
    city = fields.Str(required=False, allow_none=True)
    highest_qualification = fields.Str(required=False, allow_none=True)
    daily_time_dedication = fields.Str(required=False, allow_none=True)
    
    # Student specific fields
    country_interested = fields.Str(required=False, allow_none=True)
    country = fields.Str(required=False, allow_none=True)
    level_of_study = fields.Str(required=False, allow_none=True)
    current_cgpa = fields.Float(required=False, allow_none=True)
    cgpa = fields.Float(required=False, allow_none=True)
    college_name = fields.Str(required=False, allow_none=True)
    graduation_year = fields.Int(required=False, allow_none=True)
    intake = fields.Str(required=False, allow_none=True)
    budget = fields.Str(required=False, allow_none=True)


# PHASE 3: Pipeline movement schema
class UpdateLeadStageSchema(Schema):
    """Schema for updating lead pipeline stage."""
    pipeline_stage_id = UUID(required=True)


class LeadResponseSchema(Schema):
    """Schema for lead list response."""
    id = fields.Str()
    name = fields.Str()
    email = fields.Str()
    mobile = fields.Str()
    stage_name = fields.Str()
    lead_type = fields.Str()
