
from app import create_app
from app.extensions import db
from sqlalchemy import text

app = create_app()
with app.app_context():
    try:
        schema = db.session.execute(text("SELECT current_schema()")).fetchone()[0]
        print(f"Current schema: {schema}")
        
        # List all tables named 'users' and their schemas
        res = db.session.execute(text("SELECT table_schema, table_name FROM information_schema.tables WHERE table_name = 'users'")).fetchall()
        print("Tables named 'users':")
        for row in res:
            print(f" - Schema: {row[0]}, Table: {row[1]}")
    except Exception as e:
        print(f"Error: {e}")
