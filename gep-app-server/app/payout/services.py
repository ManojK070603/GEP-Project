from sqlalchemy import func, or_, distinct, cast, Date
from app.extensions import db
from app.reports.models import ActivityReport
from app.partnerships.models import Partnership
from app.models.user import User
from app.models.payment import Payment

class PayoutService:
    """Service for calculating user payouts based on activity reports and partnerships."""
    
    @staticmethod
    def get_payout(user_id: str) -> dict:
        """
        Calculate real-time payout for a user based on business rules.
        """
        # A. Activity Days Calculation (₹8000 if >= 25 distinct days)
        activity_days = db.session.query(
            func.count(distinct(cast(ActivityReport.created_at, Date)))
        ).filter(ActivityReport.user_id == user_id).scalar() or 0
        
        activity_bonus = 8000 if activity_days >= 25 else 0
        
        # B. Counselling Sessions Calculation (₹8000 if >= 12 sessions)
        counselling_sessions = db.session.query(
            func.count(ActivityReport.id)
        ).filter(
            ActivityReport.user_id == user_id,
            ActivityReport.activity_type.ilike('%counselling%')
        ).scalar() or 0
        
        counselling_bonus = 8000 if counselling_sessions >= 12 else 0
        
        # C. Conversions Calculation (₹25000 per conversion)
        conversions = db.session.query(
            func.count(ActivityReport.id)
        ).filter(
            ActivityReport.user_id == user_id,
            or_(
                ActivityReport.outcome.ilike('%admission%'),
                ActivityReport.outcome.ilike('%enrolled%'),
                ActivityReport.outcome.ilike('%success%')
            )
        ).scalar() or 0
        
        conversion_bonus = conversions * 25000
        
        # D. Performance Bonus (₹20000 if conversions >= 3)
        performance_bonus = 20000 if conversions >= 3 else 0
        
        # E. Referral Bonus (₹5000 per partnership)
        referrals = db.session.query(
            func.count(Partnership.id)
        ).filter(Partnership.user_id == user_id).scalar() or 0
        
        referral_bonus = referrals * 5000
        
        # F. Lead Count Bonus (Based on total reports)
        total_leads = db.session.query(
            func.count(ActivityReport.id)
        ).filter(ActivityReport.user_id == user_id).scalar() or 0
        
        lead_bonus = 0
        if total_leads >= 100:
            lead_bonus = 12000
        elif total_leads >= 75:
            lead_bonus = 8000
        elif total_leads >= 50:
            lead_bonus = 5000
        elif total_leads >= 25:
            lead_bonus = 2000
            
        # G. Payment Earnings from Converted Students
        payment_earnings = db.session.query(
            func.coalesce(func.sum(Payment.amount), 0)
        ).filter(Payment.gep_lead_id == user_id).scalar() or 0
        
        # Totals (including payment earnings)
        total_earned = (
            activity_bonus + 
            counselling_bonus + 
            conversion_bonus + 
            referral_bonus + 
            lead_bonus + 
            performance_bonus +
            float(payment_earnings)
        )
        
        # For this implementation, we'll assume all calculated is 'earned' 
        # and 'pending' is 0 unless there's a payment status field (not in requirements)
        total_pending = 0 
        
        return {
            "pending_amount": total_pending,
            "earned_amount": total_earned,
            "payment_earnings": float(payment_earnings),
            "breakdown": {
                "activity_bonus": activity_bonus,
                "counselling_bonus": counselling_bonus,
                "conversion_bonus": conversion_bonus,
                "referral_bonus": referral_bonus,
                "lead_bonus": lead_bonus,
                "performance_bonus": performance_bonus,
                "payment_earnings": float(payment_earnings)
            },
            "chart_data": {
                "activity": activity_days,
                "conversion": conversions,
                "referral": referrals
            }
        }
