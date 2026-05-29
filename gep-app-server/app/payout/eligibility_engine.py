from datetime import datetime
from sqlalchemy import func, and_, cast, Date
from typing import Dict, Any, List, Tuple
from app.extensions import db
from app.reports.models import ActivityReport
from app.partnerships.models import Partnership
from app.models.payout_rule import PayoutRule
from app.models.payout_request import PayoutRequest, PayoutStatus
from app.models.user import User
from app.models.lead import Lead, LeadType
from app.models.pipeline_stage import PipelineStage


class EligibilityEngine:
    """Engine for detecting eligible rewards and generating recommendation queue."""
    
    @staticmethod
    def get_month_start_end(year: int, month: int) -> Tuple[datetime, datetime]:
        """Get start and end datetimes for a given month/year."""
        start_date = datetime(year, month, 1, 0, 0, 0)
        if month == 12:
            end_date = datetime(year + 1, 1, 1, 0, 0, 0)
        else:
            end_date = datetime(year, month + 1, 1, 0, 0, 0)
        return start_date, end_date
    
    @staticmethod
    def check_existing_payout(user_id: str, rule_key: str, month: int, year: int) -> bool:
        """Check if payout request already exists for this combination."""
        existing = PayoutRequest.query.filter_by(
            user_id=user_id,
            rule_key=rule_key,
            month=month,
            year=year
        ).first()
        return existing is not None
    
    @staticmethod
    def get_all_active_partners() -> List[User]:
        """Get all active GEP partners."""
        return User.query.filter_by(is_active=True).all()
    
    @staticmethod
    def check_monthly_activity_allowance(partner: User, year: int, month: int) -> Dict[str, Any]:
        """Check monthly activity allowance eligibility."""
        rule_key = 'monthly_activity_allowance'
        
        if EligibilityEngine.check_existing_payout(partner.id, rule_key, month, year):
            return None
        
        start_date, end_date = EligibilityEngine.get_month_start_end(year, month)
        
        activity_days = db.session.query(
            func.count(func.distinct(cast(ActivityReport.created_at, Date)))
        ).filter(
            and_(
                ActivityReport.user_id == partner.id,
                ActivityReport.created_at >= start_date,
                ActivityReport.created_at < end_date
            )
        ).scalar() or 0
        
        if activity_days >= 25:
            return {
                'partner_id': str(partner.id),
                'partner_name': partner.full_name or partner.email,
                'partner_avatar': None,
                'rule_key': rule_key,
                'title': 'Monthly Activity Allowance',
                'description': f'Completed {activity_days} activity days (required: 25)',
                'amount': 8000,
                'proof_data': {'activity_days': activity_days, 'required': 25},
                'icon': '📞'
            }
        
        return None
    
    @staticmethod
    def check_counselling_bonus(partner: User, year: int, month: int) -> Dict[str, Any]:
        """Check counselling bonus eligibility."""
        rule_key = 'counselling_bonus'
        
        if EligibilityEngine.check_existing_payout(partner.id, rule_key, month, year):
            return None
        
        start_date, end_date = EligibilityEngine.get_month_start_end(year, month)
        
        counselling_sessions = db.session.query(
            func.count(ActivityReport.id)
        ).filter(
            and_(
                ActivityReport.user_id == partner.id,
                ActivityReport.activity_type.ilike('%counselling%'),
                ActivityReport.created_at >= start_date,
                ActivityReport.created_at < end_date
            )
        ).scalar() or 0
        
        if counselling_sessions >= 12:
            return {
                'partner_id': str(partner.id),
                'partner_name': partner.full_name or partner.email,
                'partner_avatar': None,
                'rule_key': rule_key,
                'title': 'Counselling Bonus',
                'description': f'Completed {counselling_sessions} counselling sessions (required: 12)',
                'amount': 8000,
                'proof_data': {'counselling_sessions': counselling_sessions, 'required': 12},
                'icon': '🎓'
            }
        
        return None
    
    @staticmethod
    def check_conversion_bonuses(partner: User, year: int, month: int) -> List[Dict[str, Any]]:
        """Check conversion bonuses per student."""
        conversions = []
        start_date, end_date = EligibilityEngine.get_month_start_end(year, month)
        
        converted_stage = PipelineStage.query.filter_by(name='Converted').first()
        if not converted_stage:
            return []
        
        converted_students = db.session.query(Lead).filter(
            and_(
                Lead.gep_id == partner.id,
                Lead.lead_type == LeadType.STUDENT,
                Lead.pipeline_stage_id == converted_stage.id,
                Lead.updated_at >= start_date,
                Lead.updated_at < end_date
            )
        ).all()
        
        for student in converted_students:
            rule_key = f'conversion_bonus_{str(student.id)}'
            if not EligibilityEngine.check_existing_payout(partner.id, rule_key, month, year):
                conversions.append({
                    'partner_id': str(partner.id),
                    'partner_name': partner.full_name or partner.email,
                    'partner_avatar': None,
                    'rule_key': rule_key,
                    'title': 'Conversion Bonus',
                    'description': f'Converted student: {student.name}',
                    'amount': 25000,
                    'proof_data': {'student_id': str(student.id), 'student_name': student.name},
                    'icon': '🎓'
                })
        
        return conversions
    
    @staticmethod
    def check_lead_bonus(partner: User, year: int, month: int) -> Dict[str, Any]:
        """Check lead bonus eligibility."""
        rule_key = 'lead_bonus'
        
        if EligibilityEngine.check_existing_payout(partner.id, rule_key, month, year):
            return None
        
        start_date, end_date = EligibilityEngine.get_month_start_end(year, month)
        
        total_leads = db.session.query(
            func.count(ActivityReport.id)
        ).filter(
            and_(
                ActivityReport.user_id == partner.id,
                ActivityReport.created_at >= start_date,
                ActivityReport.created_at < end_date
            )
        ).scalar() or 0
        
        amount = 0
        if total_leads >= 100:
            amount = 12000
            description = f'Generated {total_leads} leads (reached 100 milestone)'
        elif total_leads >= 75:
            amount = 8000
            description = f'Generated {total_leads} leads (reached 75 milestone)'
        elif total_leads >= 50:
            amount = 5000
            description = f'Generated {total_leads} leads (reached 50 milestone)'
        elif total_leads >= 25:
            amount = 2000
            description = f'Generated {total_leads} leads (reached 25 milestone)'
        
        if amount > 0:
            return {
                'partner_id': str(partner.id),
                'partner_name': partner.full_name or partner.email,
                'partner_avatar': None,
                'rule_key': rule_key,
                'title': 'Lead Bonus',
                'description': description,
                'amount': amount,
                'proof_data': {'total_leads': total_leads, 'bonus_amount': amount},
                'icon': '📋'
            }
        
        return None
    
    @staticmethod
    def check_performance_reward(partner: User, year: int, month: int) -> Dict[str, Any]:
        """Check performance reward eligibility (3 conversions)."""
        rule_key = 'performance_reward_3_students'
        
        if EligibilityEngine.check_existing_payout(partner.id, rule_key, month, year):
            return None
        
        start_date, end_date = EligibilityEngine.get_month_start_end(year, month)
        
        converted_stage = PipelineStage.query.filter_by(name='Converted').first()
        if not converted_stage:
            return None
        
        conversions_count = db.session.query(
            func.count(Lead.id)
        ).filter(
            and_(
                Lead.gep_id == partner.id,
                Lead.lead_type == LeadType.STUDENT,
                Lead.pipeline_stage_id == converted_stage.id,
                Lead.updated_at >= start_date,
                Lead.updated_at < end_date
            )
        ).scalar() or 0
        
        if conversions_count >= 3:
            return {
                'partner_id': str(partner.id),
                'partner_name': partner.full_name or partner.email,
                'partner_avatar': None,
                'rule_key': rule_key,
                'title': 'Performance Reward',
                'description': f'Converted {conversions_count} students this month (required: 3)',
                'amount': 20000,
                'proof_data': {'conversions_count': conversions_count, 'required': 3},
                'icon': '🎯'
            }
        
        return None
    
    @staticmethod
    def generate_eligibility_queue(year: int, month: int) -> List[Dict[str, Any]]:
        """Generate full eligibility recommendation queue for all partners."""
        queue = []
        partners = EligibilityEngine.get_all_active_partners()
        
        for partner in partners:
            # Check all rules
            activity = EligibilityEngine.check_monthly_activity_allowance(partner, year, month)
            if activity:
                queue.append(activity)
            
            counselling = EligibilityEngine.check_counselling_bonus(partner, year, month)
            if counselling:
                queue.append(counselling)
            
            conversions = EligibilityEngine.check_conversion_bonuses(partner, year, month)
            queue.extend(conversions)
            
            lead = EligibilityEngine.check_lead_bonus(partner, year, month)
            if lead:
                queue.append(lead)
            
            performance = EligibilityEngine.check_performance_reward(partner, year, month)
            if performance:
                queue.append(performance)
        
        return queue
    
    @staticmethod
    def get_dashboard_summary(year: int, month: int) -> Dict[str, Any]:
        """Get dashboard analytics summary."""
        start_date, end_date = EligibilityEngine.get_month_start_end(year, month)
        
        # Total paid this month
        total_paid = db.session.query(
            func.coalesce(func.sum(PayoutRequest.amount), 0)
        ).filter(
            and_(
                PayoutRequest.status.in_([PayoutStatus.paid, 'paid']),
                PayoutRequest.year == year,
                PayoutRequest.month == month
            )
        ).scalar() or 0
        
        # Total pending amount
        total_pending = db.session.query(
            func.coalesce(func.sum(PayoutRequest.amount), 0)
        ).filter(
            PayoutRequest.status.in_([PayoutStatus.pending, 'pending'])
        ).scalar() or 0
        
        # Total approved amount
        total_approved = db.session.query(
            func.coalesce(func.sum(PayoutRequest.amount), 0)
        ).filter(
            and_(
                PayoutRequest.status.in_([PayoutStatus.approved, 'approved']),
                PayoutRequest.year == year,
                PayoutRequest.month == month
            )
        ).scalar() or 0
        
        # Total rejected requests
        total_rejected = PayoutRequest.query.filter(
            PayoutRequest.status.in_([PayoutStatus.rejected, 'rejected'])
        ).count()
        
        # Total active partners
        total_active_partners = User.query.filter_by(is_active=True).count()
        
        # Total rewards generated
        total_rewards = PayoutRequest.query.filter(
            and_(
                PayoutRequest.year == year,
                PayoutRequest.month == month
            )
        ).count()
        
        # Total conversion bonus
        total_conversion_bonus = db.session.query(
            func.coalesce(func.sum(PayoutRequest.amount), 0)
        ).filter(
            and_(
                PayoutRequest.rule_key.ilike('conversion_bonus%'),
                PayoutRequest.year == year,
                PayoutRequest.month == month
            )
        ).scalar() or 0
        
        # Monthly growth (simplified)
        last_month = month - 1 if month > 1 else 12
        last_year = year if month > 1 else year - 1
        
        last_month_paid = db.session.query(
            func.coalesce(func.sum(PayoutRequest.amount), 0)
        ).filter(
            and_(
                PayoutRequest.status.in_([PayoutStatus.paid, 'paid']),
                PayoutRequest.year == last_year,
                PayoutRequest.month == last_month
            )
        ).scalar() or 0
        
        monthly_growth = 0.0
        if last_month_paid > 0:
            monthly_growth = ((total_paid - last_month_paid) / last_month_paid) * 100
        
        return {
            'total_paid_this_month': float(total_paid),
            'total_pending_amount': float(total_pending),
            'total_approved_amount': float(total_approved),
            'total_rejected_requests': total_rejected,
            'total_active_partners': total_active_partners,
            'total_rewards_generated': total_rewards,
            'total_conversion_bonus': float(total_conversion_bonus),
            'monthly_growth_percent': float(monthly_growth)
        }
    
    @staticmethod
    def get_charts_data(year: int, month: int) -> Dict[str, Any]:
        """Get chart data for dashboard."""
        # Monthly payout trend (last 6 months)
        trend_data = []
        for i in range(5, -1, -1):
            m = month - i
            y = year
            if m <= 0:
                m += 12
                y -= 1
            
            paid = db.session.query(
                func.coalesce(func.sum(PayoutRequest.amount), 0)
            ).filter(
                and_(
                    PayoutRequest.status.in_([PayoutStatus.paid, 'paid']),
                    PayoutRequest.year == y,
                    PayoutRequest.month == m
                )
            ).scalar() or 0
            
            trend_data.append({
                'month': f'{y}-{m:02d}',
                'amount': float(paid)
            })
        
        # Status distribution
        pending_count = PayoutRequest.query.filter(
            PayoutRequest.status.in_([PayoutStatus.pending, 'pending'])
        ).count()
        approved_count = PayoutRequest.query.filter(
            PayoutRequest.status.in_([PayoutStatus.approved, 'approved'])
        ).count()
        paid_count = PayoutRequest.query.filter(
            PayoutRequest.status.in_([PayoutStatus.paid, 'paid'])
        ).count()
        
        # Top earning partners
        top_partners = db.session.query(
            PayoutRequest.user_id,
            func.sum(PayoutRequest.amount).label('total_earned')
        ).filter(
            PayoutRequest.status.in_([PayoutStatus.approved, 'approved', PayoutStatus.paid, 'paid'])
        ).group_by(PayoutRequest.user_id).order_by(
            func.sum(PayoutRequest.amount).desc()
        ).limit(10).all()
        
        top_partners_data = []
        for partner_id, total_earned in top_partners:
            user = User.query.filter_by(id=partner_id).first()
            top_partners_data.append({
                'partner_id': str(partner_id),
                'partner_name': user.full_name or user.email if user else 'Unknown',
                'total_earned': float(total_earned)
            })
        
        # Reward category distribution
        categories = {}
        all_payouts = PayoutRequest.query.filter(
            PayoutRequest.status.in_([PayoutStatus.approved, 'approved', PayoutStatus.paid, 'paid'])
        ).all()
        
        for payout in all_payouts:
            category = payout.rule_key
            if 'conversion' in category:
                cat = 'Conversion Bonus'
            elif 'activity' in category:
                cat = 'Activity Allowance'
            elif 'counselling' in category:
                cat = 'Counselling Bonus'
            elif 'performance' in category:
                cat = 'Performance Reward'
            elif 'lead' in category:
                cat = 'Lead Bonus'
            else:
                cat = 'Other'
            
            categories[cat] = categories.get(cat, 0) + float(payout.amount)
        
        category_data = [{'category': k, 'amount': v} for k, v in categories.items()]
        
        return {
            'monthly_trend': trend_data,
            'status_distribution': {
                'pending': pending_count,
                'approved': approved_count,
                'paid': paid_count
            },
            'top_partners': top_partners_data,
            'category_distribution': category_data
        }
