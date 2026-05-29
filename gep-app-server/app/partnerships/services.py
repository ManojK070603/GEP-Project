from app.extensions import db
from app.partnerships.models import Partnership, PartnershipStatus

class PartnershipService:
    """Service for managing partnerships."""
    
    @staticmethod
    def create_partnership(data: dict, user_id: str = None) -> Partnership:
        """Create a new partnership application."""
        # Force status to PENDING for all new applications
        status = PartnershipStatus.PENDING

        partnership = Partnership(
            user_id=user_id,
            partner_name=data.get('partner_name') or data.get('name'), # Handle both for alignment
            contact_person=data.get('contact_person'),
            email=data.get('email'),
            phone=data.get('phone'),
            qualification=data.get('qualification'),
            status=status,
            notes=data.get('notes')
        )
        
        db.session.add(partnership)
        db.session.commit()
        return partnership

    @staticmethod
    def get_all_partnerships() -> list:
        """Fetch all partnership records."""
        partnerships = Partnership.query.all()
        return [p.to_dict() for p in partnerships]
