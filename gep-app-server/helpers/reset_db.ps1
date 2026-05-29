
# Check for .venv or venv and activate
if (Test-Path ".venv") {
    Write-Host "Activating .venv..."
    & ".\.venv\Scripts\Activate.ps1"
} elseif (Test-Path "venv") {
    Write-Host "Activating venv..."
    & ".\venv\Scripts\Activate.ps1"
} else {
    Write-Host "Virtual environment not found. Please create one."
    exit 1
}

# Run migration/reset commands
Write-Host "Running database reset (Drop/Create/Seed)..."
python manage.py reset_db

# Also run the external seed.py if manage.py's seed isn't sufficient (looks like it calls seed_db internally but let's be safe or just rely on manage.py which seems robust based on code view)
# based on manage.py code: reset_db calls seed_db internally.
# But verify if seed.py has MORE data.
# manage.py seed_db: creates 'Permissions', 'Roles', 'admin', 'testuser'.
# seed.py: creates 'Roles', 'Super Admin (GlobalMinds)', 'Pipeline Stages'.
# THEY ARE DIFFERENT! seed.py seems to be the custom one for this project. manage.py has generic data.
# We should run seed.py AFTER reset_db (or instead of manage.py seed_db if they conflict).
# manage.py reset_db calls seed_db. 
# Let's run seed.py strictly after.

Write-Host "Running project specific seed.py..."
python seed.py

Write-Host "Database setup complete."
