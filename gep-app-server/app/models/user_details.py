from sqlalchemy import Column, String, DateTime, ForeignKey, Integer
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import uuid
from datetime import datetime

from app.extensions import db


class UserDetails(db.Model):
    """table to store the details"""

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey('users.id'), nullable=False, unique=True)
    address = Column(String(255), nullable=True)
    city_code = Column(String(20), nullable=True)
    pincode = Column(String(20), nullable=True)
    phone_number = Column(String(20), nullable=True)
    date_of_birth = Column(DateTime, nullable=True)
    aadhar_card = Column(String(50), nullable=True)
    pan_card = Column(String(50), nullable=True)
    address_proof = Column(String(255), nullable=True)
    pan_card = Column(String(255), nullable=True)
    bank_account_proof = Column(String(255), nullable=True)
    phtograph = Column(String(255), nullable=True)
    highest_qualification = Column(String(100), nullable=True)
    time_dedication = Column(String(50), nullable=True)
    kyc_declaration_form = Column(String(255), nullable=True)
    
    






    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    


    # Relationships
    user = relationship('User', backref='user_details')


    
    def __repr__(self):
        return f'<UserDetails for User {self.user_id}>'