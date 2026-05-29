from datetime import datetime, date
from sqlalchemy import func, and_, cast, Date
from typing import Dict, Any, List, Tuple
from app.extensions import db
from app.reports.models import ActivityReport
from app.partnerships.models import Partnership
from app.models.payout_rule import PayoutRule
from app.models.payout_request import PayoutRequest, PayoutStatus
from app.models.lead import Lead, LeadType, PipelineStage


class PayoutEngineService:
    """Service for detecting and creating payout requests."""
    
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
    def check_existing_request(user_id: str, rule_key: str, month: int, year: int) -> bool:
        """Check if payout request already exists for this combination."""
        existing = PayoutRequest.query.filter_by(
            user_id=user_id,
            rule_key=rule_key,
            month=month,
            year=year
        ).first()
        return existing is not None
    
    @staticmethod
    def check_monthly_activity_allowance(user_id: str, year: int, month: int) -> Tuple[bool, int, Dict]:
        """Check if user qualifies for monthly activity allowance (25 days, ₹8000)."""
        rule_key = 'monthly_activity_allowance'
        
        if PayoutEngineService.check_existing_request(user_id, rule_key, month, year):
            return False, 0, {}
        
        start_date, end_date = PayoutEngineService.get_month_start_end(year, month)
        
        activity_days = db.session.query(
            func.count(func.distinct(cast(ActivityReport.created_at, Date)))
        ).filter(
            and_(
                ActivityReport.user_id == user_id,
                ActivityReport.created_at >= start_date,
                ActivityReport.created_at < end_date
            )
        ).scalar() or 0
        
        if activity_days >= 25:
            proof = {'activity_days': activity_days, 'required': 25}
            return True, 8000, proof
        
        return False, 0, {}
    
    @staticmethod
    def check_counselling_bonus(user_id: str, year: int, month: int) -> Tuple[bool, int, Dict]:
        """Check if user qualifies for counselling bonus (12 sessions, ₹8000)."""
        rule_key = 'counselling_bonus'
        
        if PayoutEngineService.check_existing_request(user_id, rule_key, month, year):
            return False, 0, {}
        
        start_date, end_date = PayoutEngineService.get_month_start_end(year, month)
        
        counselling_sessions = db.session.query(
            func.count(ActivityReport.id)
        ).filter(
            and_(
                ActivityReport.user_id == user_id,
                ActivityReport.activity_type.ilike('%counselling%'),
                ActivityReport.created_at >= start_date,
                ActivityReport.created_at < end_date
            )
        ).scalar() or 0
        
        if counselling_sessions >= 12:
            proof = {'counselling_sessions': counselling_sessions, 'required': 12}
            return True, 8000, proof
        
        return False, 0, {}
    
    @staticmethod
    def check_conversion_bonus(user_id: str, year: int, month: int) -> Tuple[bool, int, Dict]:
        """Check conversion bonus per student (₹25000 each)."""
        rule_key = 'conversion_bonus'
        total_amount = 0
        conversions_list = []
        
        start_date, end_date = PayoutEngineService.get_month_start_end(year, month)
        
        # Get converted stage
        converted_stage = PipelineStage.query.filter_by(name='Converted').first()
        
        if not converted_stage:
            return False, 0, {}
        
        # Get all students converted this month attributed to this user
        converted_students = db.session.query(Lead).filter(
            and_(
                Lead.gep_id == user_id,
                Lead.lead_type == LeadType.STUDENT,
                Lead.pipeline_stage_id == converted_stage.id,
                Lead.updated_at >= start_date,
                Lead.updated_at < end_date
            )
        ).all()
        
        for student in converted_students:
            # Check if we already created a request for this student
            # We'll use student_id in rule_key for uniqueness per conversion
            per_student_rule_key = f'conversion_bonus_{str(student.id)}'
            if not PayoutEngineService.check_existing_request(user_id, per_student_rule_key, month, year):
                total_amount += 25000
                conversions_list.append({
                    'student_id': str(student.id),
                    'student_name': student.name
                })
        
        if total_amount > 0:
            proof = {'conversions': conversions_list, 'total_conversions': len(conversions_list)}
            return True, total_amount, proof
        
        return False, 0, {}
    
    @staticmethod
    def check_lead_bonus(user_id: str, year: int, month: int) -> Tuple[bool, int, Dict]:
        """Check lead bonus (25/50/75/100)."""
        rule_key = 'lead_bonus'
        
        if PayoutEngineService.check_existing_request(user_id, rule_key, month, year):
            return False, 0, {}
        
        start_date, end_date = PayoutEngineService.get_month_start_end(year, month)
        
        total_leads = db.session.query(
            func.count(ActivityReport.id)
        ).filter(
            and_(
                ActivityReport.user_id == user_id,
                ActivityReport.created_at >= start_date,
                ActivityReport.created_at < end_date
            )
        ).scalar() or 0
        
        amount = 0
        if total_leads >= 100:
            amount = 12000
        elif total_leads >= 75:
            amount = 8000
        elif total_leads >= 50:
            amount = 5000
        elif total_leads >= 25:
            amount = 2000
        
        if amount > 0:
            proof = {'total_leads': total_leads, 'bonus_amount': amount}
            return True, amount, proof
        
        return False, 0, {}
    
    @staticmethod
    def check_performance_reward(user_id: str, year: int, month: int) -> Tuple[bool, int, Dict]:
        """Check performance reward (3 conversions, ₹20000)."""
        rule_key = 'performance_reward_3_students'
        
        if PayoutEngineService.check_existing_request(user_id, rule_key, month, year):
            return False, 0, {}
        
        start_date, end_date = PayoutEngineService.get_month_start_end(year, month)
        
        # Get converted stage
        converted_stage = PipelineStage.query.filter_by(name='Converted').first()
        
        if not converted_stage:
            return False, 0, {}
        
        conversions_count = db.session.query(
            func.count(Lead.id)
        ).filter(
            and_(
                Lead.gep_id == user_id,
                Lead.lead_type == LeadType.STUDENT,
                Lead.pipeline_stage_id == converted_stage.id,
                Lead.updated_at >= start_date,
                Lead.updated_at < end_date
            )
        ).scalar() or 0
        
        if conversions_count >= 3:
            proof = {'conversions_count': conversions_count, 'required': 3}
            return True, 20000, proof
        
        return False, 0, {}
    
    @staticmethod
    def detect_and_create_payouts(user_id: str, year: int, month: int) -> List[Dict]:
        """Detect all eligible rewards and create payout requests."""
        created_payouts = []
        
        try:
            # Check all rules
            checks = [
                (PayoutEngineService.check_monthly_activity_allowance, 'Monthly Activity Allowance'),
                (PayoutEngineService.check_counselling_bonus, 'Counselling Bonus'),
                (PayoutEngineService.check_lead_bonus, 'Lead Bonus'),
                (PayoutEngineService.check_performance_reward, 'Performance Reward'),
            ]
            
            for check_func, title in checks:
                eligible, amount, proof = check_func(user_id, year, month)
                if eligible:
                    # Create payout request
                    rule_key = check_func.__name__.replace('check_', '')
                    if not PayoutEngineService.check_existing_request(user_id, rule_key, month, year):
                        payout_request = PayoutRequest(
                            user_id=user_id,
                            rule_key=rule_key,
                            title=title,
                            amount=amount,
                            month=month,
                            year=year,
                            status=PayoutStatus.pending,
                            proof_data=proof
                        )
                        db.session.add(payout_request)
                        created_payouts.append(payout_request.to_dict())
                        print(f"PAYOUT REQUEST CREATED: User={user_id}, Rule={rule_key}, Amount={amount}")
                    else:
                        print(f"PAYOUT DUPLICATE PREVENTED: User={user_id}, Rule={rule_key}")
            
            # Handle conversion bonus separately (per student)
            conversion_eligible, conversion_amount, conversion_proof = PayoutEngineService.check_conversion_bonus(user_id, year, month)
            if conversion_eligible:
                for conversion in conversion_proof.get('conversions', []):
                    rule_key = f'conversion_bonus_{conversion["student_id"]}'
                    if not PayoutEngineService.check_existing_request(user_id, rule_key, month, year):
                        payout_request = PayoutRequest(
                            user_id=user_id,
                            rule_key=rule_key,
                            title='Conversion Bonus',
                            amount=25000,
                            month=month,
                            year=year,
                            status=PayoutStatus.pending,
                            proof_data=conversion
                        )
                        db.session.add(payout_request)
                        created_payouts.append(payout_request.to_dict())
                        print(f"PAYOUT REQUEST CREATED: User={user_id}, Rule={rule_key}, Amount=25000")
                    else:
                        print(f"PAYOUT DUPLICATE PREVENTED: User={user_id}, Rule={rule_key}")
            
            db.session.commit()
            
        except Exception as e:
            db.session.rollback()
            print(f"Error detecting payouts: {str(e)}")
            raise
        
        return created_payouts
    
    @staticmethod
    def initialize_default_rules():
        """Initialize default payout rules in database if they don't exist."""
        default_rules = [
            {
                'rule_key': 'monthly_activity_allowance',
                'title': 'Monthly Activity Allowance',
                'description': '₹8000 for 25 active days',
                'amount': 8000,
                'threshold': 25,
                'is_active': True
            },
            {
                'rule_key': 'counselling_bonus',
                'title': 'Counselling Bonus',
                'description': '₹8000 for 12 counselling sessions',
                'amount': 8000,
                'threshold': 12,
                'is_active': True
            },
            {
                'rule_key': 'conversion_bonus',
                'title': 'Conversion Bonus',
                'description': '₹25000 per student conversion',
                'amount': 25000,
                'threshold': 1,
                'is_active': True
            },
            {
                'rule_key': 'lead_bonus',
                'title': 'Lead Bonus',
                'description': 'Bonus for lead count milestones (25/50/75/100)',
                'amount': 2000,
                'threshold': 25,
                'is_active': True
            },
            {
                'rule_key': 'performance_reward_3_students',
                'title': 'Performance Reward',
                'description': '₹20000 for 3 conversions in a month',
                'amount': 20000,
                'threshold': 3,
                'is_active': True
            }
        ]
        
        for rule_data in default_rules:
            existing = PayoutRule.query.filter_by(rule_key=rule_data['rule_key']).first()
            if not existing:
                new_rule = PayoutRule(
                    rule_key=rule_data['rule_key'],
                    title=rule_data['title'],
                    description=rule_data['description'],
                    amount=rule_data['amount'],
                    threshold=rule_data['threshold'],
                    is_active=rule_data['is_active']
                )
                db.session.add(new_rule)
        
        db.session.commit()
