#!/usr/bin/env python3
"""
Seed student pipeline stages for CRM
"""

import os
import sys

# Add the project root to Python path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app import create_app
from app.extensions import db
from app.models.pipeline_stage import PipelineStage

app = create_app()

with app.app_context():
    # Desired pipeline stages
    stages = [
        ('Leads', 1),
        ('Watchlist', 2),
        ('Followup', 3),
        ('Counselling', 4),
        ('Converted', 5),
        ('Rejected', 6)
    ]
    
    for name, order_no in stages:
        existing = PipelineStage.query.filter_by(name=name).first()
        if not existing:
            stage = PipelineStage(name=name, order_no=order_no)
            db.session.add(stage)
            print(f"Created pipeline stage: {name}")
        else:
            # Update order if name matches but order is different
            if existing.order_no != order_no:
                existing.order_no = order_no
                print(f"Updated pipeline stage order: {name} -> {order_no}")
    
    db.session.commit()
    print("Pipeline stages setup completed!")
