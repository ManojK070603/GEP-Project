from sqlalchemy import func, or_
from app.extensions import db
from app.reports.models import ActivityReport
from app.models.user import User

class PerformanceService:
    """Service for calculating performance analytics from activity reports."""
    
    @staticmethod
    def get_dashboard(user_id: str) -> dict:
        """
        Calculate dashboard analytics for a user and overall rankings.
        
        Formula: score = (conversions * 10) + (total_hours * 2)
        Conversions: outcome contains 'success' or 'admission'
        """
        # 1. Fetch all users to calculate rankings
        users = User.query.filter_by(deleted_at=None).all()
        
        # 2. Use aggregation to get stats for all users in one go if possible
        # For simplicity and accuracy in score calculation, we'll fetch stats per user
        # but SQLAlchemy func.count/sum is used.
        
        leaderboard = []
        
        for user in users:
            stats = db.session.query(
                func.count(ActivityReport.id).label('total_reports'),
                func.sum(ActivityReport.time_spent).label('total_hours'),
                func.count(ActivityReport.id).filter(
                    or_(
                        ActivityReport.outcome.ilike('%success%'),
                        ActivityReport.outcome.ilike('%admission%')
                    )
                ).label('conversions')
            ).filter(ActivityReport.user_id == user.id).first()
            
            total_reports = stats.total_reports or 0
            total_hours = float(stats.total_hours or 0)
            conversions = stats.conversions or 0
            
            score = (conversions * 10) + (total_hours * 2)
            
            leaderboard.append({
                'user_id': str(user.id),
                'name': f"{user.first_name} {user.last_name}".strip(),
                'initials': (user.first_name[0] if user.first_name else "") + (user.last_name[0] if user.last_name else ""),
                'score': score,
                'leads': conversions,
                'percentage': f"{int((conversions/total_reports * 100) if total_reports > 0 else 0)}%",
                'company': 'GEP Partner'
            })
            
        # 3. Sort leaderboard by score descending
        leaderboard.sort(key=lambda x: x['score'], reverse=True)
        
        # 4. Assign ranks
        for i, entry in enumerate(leaderboard):
            entry['rank'] = i + 1
            
        # 5. Extract current user data
        my_perf = next((item for item in leaderboard if item['user_id'] == str(user_id)), None)
        
        if not my_perf:
            # Fallback if user has no reports and wasn't in list (shouldn't happen with User.query)
            my_perf = {
                'score': 0,
                'rank': len(leaderboard) + 1,
                'leads_converted': 0,
                'total_participants': len(leaderboard)
            }
        else:
            # Format for the required output
            my_perf = {
                'score': my_perf['score'],
                'rank': my_perf['rank'],
                'leads_converted': my_perf['leads'],
                'total_participants': len(leaderboard),
                'leads_count': next((db.session.query(func.count(ActivityReport.id)).filter(ActivityReport.user_id == user_id).scalar() or 0), 0),
                'conversions': my_perf['leads']
            }
            
        # 6. Get Top 5
        top_performers = leaderboard[:5]
        
        # 7. Get Bottom 5 (excluding top 5 if possible)
        bottom_performers = leaderboard[-5:] if len(leaderboard) > 5 else []
        
        return {
            'my_performance': my_perf,
            'top_performers': top_performers,
            'bottom_performers': bottom_performers
        }

    @staticmethod
    def get_performance_by_user(user_id: str) -> dict:
        """Legacy support or simplified fetch."""
        data = PerformanceService.get_dashboard(user_id)
        return data['my_performance']

    @staticmethod
    def get_all_performance() -> list:
        """Legacy support."""
        # Just return the leaderboard sorted by rank
        data = PerformanceService.get_dashboard(None)
        return data['top_performers']
