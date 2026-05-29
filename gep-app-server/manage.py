#!/usr/bin/env python3
"""
Management script for RBAC Flask application.
Handles database initialization, migrations, and seeding.
"""

import os
import sys
import click
from flask.cli import with_appcontext
from flask import current_app
from datetime import datetime

# Add the project root to Python path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app import create_app
from app.extensions import db
from app.models import User, Role, Permission, UserRole, RolePermission
from app.utils.constants import (
    ROLE_SUPER_ADMIN, ROLE_ADMIN, ROLE_USER, ROLE_READONLY,
    PERMISSION_USER_CREATE, PERMISSION_USER_READ, PERMISSION_USER_UPDATE, 
    PERMISSION_USER_DELETE, PERMISSION_USER_LIST,
    PERMISSION_ROLE_CREATE, PERMISSION_ROLE_READ, PERMISSION_ROLE_UPDATE,
    PERMISSION_ROLE_DELETE, PERMISSION_ROLE_LIST, PERMISSION_ROLE_ASSIGN,
    PERMISSION_PERMISSION_CREATE, PERMISSION_PERMISSION_READ, PERMISSION_PERMISSION_UPDATE,
    PERMISSION_PERMISSION_DELETE, PERMISSION_PERMISSION_LIST, PERMISSION_PERMISSION_ASSIGN,
    PERMISSION_SYSTEM_ADMIN, PERMISSION_SYSTEM_READ
)


def create_cli_app():
    """Create Flask app for CLI commands."""
    return create_app()


@click.group()
def cli():
    """RBAC Flask Application Management CLI."""
    pass


@cli.command()
@click.option('--drop', is_flag=True, help='Drop all tables before creating')
@with_appcontext
def init_db(drop):
    """Initialize the database."""
    if drop:
        click.echo('Dropping all tables...')
        db.drop_all()
    
    click.echo('Creating all tables...')
    db.create_all()
    click.echo('Database initialized successfully!')


@cli.command()
@with_appcontext
def seed_db():
    """Seed the database with initial data."""
    click.echo('Seeding database with initial data...')
    
    try:
        # Create default permissions
        permissions_data = [
            # User permissions
            (PERMISSION_USER_CREATE, 'user', 'create', 'Create new users'),
            (PERMISSION_USER_READ, 'user', 'read', 'Read user information'),
            (PERMISSION_USER_UPDATE, 'user', 'update', 'Update user information'),
            (PERMISSION_USER_DELETE, 'user', 'delete', 'Delete users'),
            (PERMISSION_USER_LIST, 'user', 'list', 'List all users'),
            
            # Role permissions
            (PERMISSION_ROLE_CREATE, 'role', 'create', 'Create new roles'),
            (PERMISSION_ROLE_READ, 'role', 'read', 'Read role information'),
            (PERMISSION_ROLE_UPDATE, 'role', 'update', 'Update role information'),
            (PERMISSION_ROLE_DELETE, 'role', 'delete', 'Delete roles'),
            (PERMISSION_ROLE_LIST, 'role', 'list', 'List all roles'),
            (PERMISSION_ROLE_ASSIGN, 'role', 'assign', 'Assign roles to users'),
            
            # Permission permissions
            (PERMISSION_PERMISSION_CREATE, 'permission', 'create', 'Create new permissions'),
            (PERMISSION_PERMISSION_READ, 'permission', 'read', 'Read permission information'),
            (PERMISSION_PERMISSION_UPDATE, 'permission', 'update', 'Update permission information'),
            (PERMISSION_PERMISSION_DELETE, 'permission', 'delete', 'Delete permissions'),
            (PERMISSION_PERMISSION_LIST, 'permission', 'list', 'List all permissions'),
            (PERMISSION_PERMISSION_ASSIGN, 'permission', 'assign', 'Assign permissions to roles'),
            
            # System permissions
            (PERMISSION_SYSTEM_ADMIN, 'system', 'admin', 'Full system administration'),
            (PERMISSION_SYSTEM_READ, 'system', 'read', 'Read system information'),
        ]
        
        created_permissions = {}
        for name, resource, action, description in permissions_data:
            permission = Permission.query.filter_by(name=name).first()
            if not permission:
                permission = Permission(
                    name=name,
                    resource=resource,
                    action=action,
                    description=description,
                    is_system_permission=True
                )
                db.session.add(permission)
                click.echo(f'Created permission: {name}')
            created_permissions[name] = permission
        
        db.session.commit()
        
        # Create default roles
        roles_data = [
            (ROLE_SUPER_ADMIN, 'Super Administrator', 'Full system access', None),
            (ROLE_ADMIN, 'Administrator', 'Administrative access', None),
            (ROLE_USER, 'User', 'Standard user access', None),
            (ROLE_READONLY, 'Read Only', 'Read-only access', None),
        ]
        
        created_roles = {}
        for name, display_name, description, parent_name in roles_data:
            role = Role.query.filter_by(name=name).first()
            if not role:
                parent_id = None
                if parent_name and parent_name in created_roles:
                    parent_id = created_roles[parent_name].id
                
                role = Role(
                    name=name,
                    display_name=display_name,
                    description=description,
                    parent_id=parent_id,
                    is_system_role=True
                )
                db.session.add(role)
                click.echo(f'Created role: {name}')
            created_roles[name] = role
        
        db.session.commit()
        
        # Assign permissions to roles
        role_permissions = {
            ROLE_SUPER_ADMIN: [],  # Super admin gets all permissions automatically
            ROLE_ADMIN: [
                PERMISSION_USER_CREATE, PERMISSION_USER_READ, PERMISSION_USER_UPDATE, 
                PERMISSION_USER_DELETE, PERMISSION_USER_LIST,
                PERMISSION_ROLE_CREATE, PERMISSION_ROLE_READ, PERMISSION_ROLE_UPDATE,
                PERMISSION_ROLE_DELETE, PERMISSION_ROLE_LIST, PERMISSION_ROLE_ASSIGN,
                PERMISSION_PERMISSION_CREATE, PERMISSION_PERMISSION_READ, PERMISSION_PERMISSION_UPDATE,
                PERMISSION_PERMISSION_DELETE, PERMISSION_PERMISSION_LIST, PERMISSION_PERMISSION_ASSIGN,
                PERMISSION_SYSTEM_READ
            ],
            ROLE_USER: [
                PERMISSION_USER_READ, PERMISSION_ROLE_READ, PERMISSION_PERMISSION_READ
            ],
            ROLE_READONLY: [
                PERMISSION_USER_READ, PERMISSION_USER_LIST,
                PERMISSION_ROLE_READ, PERMISSION_ROLE_LIST,
                PERMISSION_PERMISSION_READ, PERMISSION_PERMISSION_LIST,
                PERMISSION_SYSTEM_READ
            ]
        }
        
        for role_name, permission_names in role_permissions.items():
            role = created_roles[role_name]
            for permission_name in permission_names:
                permission = created_permissions[permission_name]
                
                # Check if assignment already exists
                existing = RolePermission.query.filter_by(
                    role_id=role.id,
                    permission_id=permission.id
                ).first()
                
                if not existing:
                    role_permission = RolePermission(
                        role_id=role.id,
                        permission_id=permission.id
                    )
                    db.session.add(role_permission)
        
        db.session.commit()
        
        # Create default admin user
        admin_user = User.query.filter_by(username='admin').first()
        if not admin_user:
            admin_user = User(
                username='admin',
                email='admin@example.com',
                password='Admin123!',  # This will be hashed automatically
                first_name='System',
                last_name='Administrator',
                is_active=True,
                is_verified=True,
                is_superuser=True
            )
            db.session.add(admin_user)
            db.session.commit()
            
            # Assign super admin role
            admin_role = created_roles[ROLE_SUPER_ADMIN]
            user_role = UserRole(
                user_id=admin_user.id,
                role_id=admin_role.id
            )
            db.session.add(user_role)
            db.session.commit()
            
            click.echo('Created admin user: admin / Admin123!')
        
        # Create test user
        test_user = User.query.filter_by(username='testuser').first()
        if not test_user:
            test_user = User(
                username='testuser',
                email='test@example.com',
                password='Test123!',
                first_name='Test',
                last_name='User',
                is_active=True,
                is_verified=True
            )
            db.session.add(test_user)
            db.session.commit()
            
            # Assign user role
            user_role_obj = created_roles[ROLE_USER]
            user_role = UserRole(
                user_id=test_user.id,
                role_id=user_role_obj.id
            )
            db.session.add(user_role)
            db.session.commit()
            
            click.echo('Created test user: testuser / Test123!')
        
        click.echo('Database seeded successfully!')
        
    except Exception as e:
        db.session.rollback()
        click.echo(f'Error seeding database: {e}')
        raise


@cli.command()
@with_appcontext
def reset_db():
    """Reset the database (drop, create, seed)."""
    click.echo('Resetting database...')
    
    # Drop all tables
    db.drop_all()
    click.echo('Dropped all tables')
    
    # Create all tables
    db.create_all()
    click.echo('Created all tables')
    
    # Seed with initial data
    ctx = click.get_current_context()
    ctx.invoke(seed_db)


@cli.command()
@click.option('--username', prompt=True, help='Username for the new admin user')
@click.option('--email', prompt=True, help='Email for the new admin user')
@click.option('--password', prompt=True, hide_input=True, confirmation_prompt=True, help='Password for the new admin user')
@click.option('--first-name', prompt=True, help='First name')
@click.option('--last-name', prompt=True, help='Last name')
@with_appcontext
def create_admin(username, email, password, first_name, last_name):
    """Create a new admin user."""
    try:
        # Check if user already exists
        existing_user = User.query.filter_by(username=username).first()
        if existing_user:
            click.echo(f'User {username} already exists!')
            return
        
        existing_email = User.query.filter_by(email=email).first()
        if existing_email:
            click.echo(f'Email {email} already exists!')
            return
        
        # Create admin user
        admin_user = User(
            username=username,
            email=email,
            password=password,
            first_name=first_name,
            last_name=last_name,
            is_active=True,
            is_verified=True,
            is_superuser=True
        )
        db.session.add(admin_user)
        db.session.commit()
        
        # Assign admin role
        admin_role = Role.query.filter_by(name=ROLE_ADMIN).first()
        if admin_role:
            user_role = UserRole(
                user_id=admin_user.id,
                role_id=admin_role.id
            )
            db.session.add(user_role)
            db.session.commit()
        
        click.echo(f'Admin user {username} created successfully!')
        
    except Exception as e:
        db.session.rollback()
        click.echo(f'Error creating admin user: {e}')


@cli.command()
@with_appcontext
def list_users():
    """List all users."""
    users = User.query.filter(User.deleted_at.is_(None)).all()
    
    click.echo(f'{"ID":<36} {"Username":<20} {"Email":<30} {"Active":<8} {"Super":<8} {"Roles"}')
    click.echo('-' * 120)
    
    for user in users:
        roles = ', '.join([role.name for role in user.get_roles()])
        click.echo(f'{str(user.id):<36} {user.username:<20} {user.email:<30} {str(user.is_active):<8} {str(user.is_superuser):<8} {roles}')


@cli.command()
@with_appcontext
def list_roles():
    """List all roles."""
    roles = Role.query.filter(Role.deleted_at.is_(None)).all()
    
    click.echo(f'{"ID":<36} {"Name":<20} {"Display Name":<30} {"Active":<8} {"System":<8}')
    click.echo('-' * 120)
    
    for role in roles:
        click.echo(f'{str(role.id):<36} {role.name:<20} {role.display_name:<30} {str(role.is_active):<8} {str(role.is_system_role):<8}')


@cli.command()
@with_appcontext
def list_permissions():
    """List all permissions."""
    permissions = Permission.query.filter(Permission.deleted_at.is_(None)).all()
    
    click.echo(f'{"ID":<36} {"Name":<30} {"Resource":<15} {"Action":<15} {"Active":<8}')
    click.echo('-' * 120)
    
    for permission in permissions:
        click.echo(f'{str(permission.id):<36} {permission.name:<30} {permission.resource:<15} {permission.action:<15} {str(permission.is_active):<8}')


@cli.command()
@click.option('--host', default='127.0.0.1', help='Host to run the server on')
@click.option('--port', default=5000, help='Port to run the server on')
@click.option('--debug', is_flag=True, help='Run in debug mode')
def run(host, port, debug):
    """Run the Flask development server."""
    app = create_cli_app()
    app.run(host=host, port=port, debug=debug)


if __name__ == '__main__':
    app = create_cli_app()
    with app.app_context():
        cli()