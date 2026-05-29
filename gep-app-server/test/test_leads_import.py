#!/usr/bin/env python3
"""
Test leads module imports
"""

try:
    from app.leads.routes import leads_bp
    print("✓ leads_bp imported successfully")
    print(f"Blueprint name: {leads_bp.name}")
    print(f"URL prefix: {leads_bp.url_prefix}")
    
    # Check routes
    for rule in leads_bp.url_map.iter_rules():
        print(f"Route: {rule.methods} {rule.rule} -> {rule.endpoint}")
        
except Exception as e:
    print(f"✗ Error importing leads module: {e}")
    import traceback
    traceback.print_exc()