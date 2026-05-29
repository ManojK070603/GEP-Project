#!/usr/bin/env python3
"""
Test JWT functionality
"""

from app import create_app
from flask_jwt_extended import jwt_required, get_jwt_identity
from flask import jsonify

app = create_app()

@app.route('/test-jwt', methods=['GET'])
@jwt_required()
def test_jwt():
    current_user = get_jwt_identity()
    return jsonify({"user_id": current_user, "message": "JWT working!"})

if __name__ == '__main__':
    app.run(debug=True, port=5001)