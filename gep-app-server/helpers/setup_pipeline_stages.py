#!/usr/bin/env python3
"""
Seed pipeline stages for CRM
"""

from app import create_app
from app.extensions import db
from app.models.pipeline_stage import PipelineStage

app = create_app()

with app.app_context():
    # Create pipeline stages if they don't exist
    stages = [
        ('Lead', 1),
        ('Qualified', 2),
        ('Proposal', 3),
        ('Negotiation', 4),
        ('Closed Won', 5),
        ('Closed Lost', 6)
    ]
    
    for name, order_no in stages:
        existing = PipelineStage.query.filter_by(name=name).first()
        if not existing:
            stage = PipelineStage(name=name, order_no=order_no)
            db.session.add(stage)
            print(f"Created pipeline stage: {name}")
    
    db.session.commit()
    print("Pipeline stages setup completed!")