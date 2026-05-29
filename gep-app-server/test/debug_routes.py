#!/usr/bin/env python3
"""
Debug script to check registered routes
"""

from app import create_app

app = create_app()

print("=== Registered Routes ===")
for rule in app.url_map.iter_rules():
    print(f"{rule.methods} {rule.rule} -> {rule.endpoint}")