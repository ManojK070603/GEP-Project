from app import create_app
from app.extensions import db
from app.models.user import User
from app.utils.hashing import hash_password

app = create_app()

with app.app_context():

    email = "manoj@gmail.com"

    existing_user = User.query.filter_by(email=email).first()

    if existing_user:
        print("User already exists. Updating password...")
        existing_user.password_hash = hash_password("123456")
        db.session.commit()
        print("Password updated successfully.")
    else:
        print("Creating new user...")
        new_user = User(
            username="manoj",
            email=email,
            first_name="Manoj",
            last_name="K",
            role="super_admin",
            password_hash=hash_password("123456"),
            is_active=True,
            is_superuser=True,
        )

        db.session.add(new_user)
        db.session.commit()
        print("User created successfully.")