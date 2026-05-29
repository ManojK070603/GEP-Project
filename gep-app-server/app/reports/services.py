from app.extensions import db
from app.reports.models import ActivityReport
from app.models.user import User
from app.models.user_details import UserDetails

class ReportService:
    """Service for managing activity reports."""
    
    @staticmethod
    def create_report(data: dict, user_id: str = None) -> ActivityReport:
        """
        Create a new activity report.
        
        Args:
            data: Dictionary containing report data.
            user_id: Optional ID of the user creating the report.
            
        Returns:
            The created ActivityReport instance.
        """
        report = ActivityReport(
            user_id=user_id,
            type=data.get('type'),
            activity_type=data.get('activity_type'),
            institution=data.get('institution'),
            purpose=data.get('purpose'),
            outcome=data.get('outcome'),
            time_spent=data.get('time_spent'),
            image_url=data.get('image_url')
        )
        
        db.session.add(report)
        db.session.commit()
        return report

    @staticmethod
    def get_reports() -> list:
        """
        Fetch all activity reports ordered by latest first.
        
        Returns:
            List of report dictionaries.
        """
        reports = db.session.query(ActivityReport, User, UserDetails) \
            .join(User, ActivityReport.user_id == User.id) \
            .outerjoin(UserDetails, User.id == UserDetails.user_id) \
            .order_by(ActivityReport.created_at.desc()) \
            .all()
        
        response = []
        for report, user, details in reports:
            res = report.to_dict()
            res['user'] = {
                "first_name": user.first_name,
                "last_name": user.last_name,
                "email": user.email,
                "phone_number": details.phone_number if details else None,
                "gep_id": user.gep_id
            }
            response.append(res)
            
        return response

    @staticmethod
    def update_report(report_id: str, data: dict) -> ActivityReport:
        """
        Update an existing activity report.
        """
        report = ActivityReport.query.get(report_id)
        if not report:
            return None
            
        if 'type' in data:
            report.type = data['type']
        if 'activity_type' in data:
            report.activity_type = data['activity_type']
        if 'institution' in data:
            report.institution = data['institution']
        if 'purpose' in data:
            report.purpose = data['purpose']
        if 'outcome' in data:
            report.outcome = data['outcome']
        if 'time_spent' in data:
            report.time_spent = data['time_spent']
        if 'image_url' in data:
            report.image_url = data['image_url']
            
        db.session.commit()
        return report
