# PowerShell Script to Fix Migration Issues on Windows
# Run this from the project root directory

Write-Host "=== GEP App Server - Migration Fix Script ===" -ForegroundColor Cyan
Write-Host ""

# Check if virtual environment is activated
if (-not $env:VIRTUAL_ENV) {
    Write-Host "ERROR: Virtual environment not activated!" -ForegroundColor Red
    Write-Host "Please activate your virtual environment first:" -ForegroundColor Yellow
    Write-Host "  .\venv\Scripts\Activate.ps1" -ForegroundColor Yellow
    exit 1
}

Write-Host "Step 1: Checking current migration status..." -ForegroundColor Green
alembic current

Write-Host ""
Write-Host "Step 2: Options for fixing migrations:" -ForegroundColor Green
Write-Host "  [1] Reset to base and reapply all migrations (RECOMMENDED - will drop all data)"
Write-Host "  [2] Try to continue from current state"
Write-Host "  [3] Manual fix (you'll run SQL commands yourself)"
Write-Host ""

$choice = Read-Host "Enter your choice (1, 2, or 3)"

switch ($choice) {
    "1" {
        Write-Host ""
        Write-Host "WARNING: This will DROP ALL DATA in your database!" -ForegroundColor Red
        $confirm = Read-Host "Type 'YES' to confirm"
        
        if ($confirm -eq "YES") {
            Write-Host "Downgrading to base..." -ForegroundColor Yellow
            
            # Try to downgrade, but it might fail
            try {
                alembic downgrade base 2>&1
            } catch {
                Write-Host "Downgrade failed (expected). Continuing with manual reset..." -ForegroundColor Yellow
            }
            
            Write-Host ""
            Write-Host "Please run these SQL commands in your PostgreSQL client:" -ForegroundColor Cyan
            Write-Host @"
-- Connect to your database and run:
DROP TABLE IF EXISTS alembic_version CASCADE;
DROP TABLE IF EXISTS invite_table CASCADE;
DROP TABLE IF EXISTS user_details CASCADE;
DROP TABLE IF EXISTS gep_lead_details CASCADE;
DROP TABLE IF EXISTS student_lead_details CASCADE;
DROP TABLE IF EXISTS leads CASCADE;
DROP TABLE IF EXISTS pipeline_stages CASCADE;
DROP TABLE IF EXISTS gep_count CASCADE;
DROP TABLE IF EXISTS gmi_count CASCADE;
DROP TABLE IF EXISTS qr_tokens CASCADE;
DROP TABLE IF EXISTS audit_logs CASCADE;
DROP TABLE IF EXISTS user_roles CASCADE;
DROP TABLE IF EXISTS role_permissions CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS roles CASCADE;
DROP TABLE IF EXISTS permissions CASCADE;
DROP TYPE IF EXISTS usertype CASCADE;
DROP TYPE IF EXISTS tokenstatus CASCADE;
DROP TYPE IF EXISTS onboarding_status_enum CASCADE;
"@
            Write-Host ""
            $continue = Read-Host "After running the SQL commands above, press Enter to continue with fresh migrations"
            
            Write-Host "Applying all migrations from scratch..." -ForegroundColor Green
            alembic upgrade head
            
            if ($LASTEXITCODE -eq 0) {
                Write-Host ""
                Write-Host "SUCCESS! Migrations applied successfully." -ForegroundColor Green
                Write-Host "Don't forget to run your seed scripts to populate initial data." -ForegroundColor Yellow
            } else {
                Write-Host ""
                Write-Host "ERROR: Migration failed. Check the error messages above." -ForegroundColor Red
            }
        } else {
            Write-Host "Aborted." -ForegroundColor Yellow
        }
    }
    
    "2" {
        Write-Host ""
        Write-Host "Attempting to upgrade from current state..." -ForegroundColor Yellow
        alembic upgrade head
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host ""
            Write-Host "SUCCESS! Migrations applied successfully." -ForegroundColor Green
        } else {
            Write-Host ""
            Write-Host "ERROR: Migration failed. You may need to use option 1 or 3." -ForegroundColor Red
        }
    }
    
    "3" {
        Write-Host ""
        Write-Host "Manual Fix Instructions:" -ForegroundColor Cyan
        Write-Host "1. Check your current migration version:" -ForegroundColor White
        Write-Host "   SELECT * FROM alembic_version;" -ForegroundColor Gray
        Write-Host ""
        Write-Host "2. Check which tables exist:" -ForegroundColor White
        Write-Host "   SELECT table_name FROM information_schema.tables WHERE table_schema = 'public';" -ForegroundColor Gray
        Write-Host ""
        Write-Host "3. See fix_windows_migration.sql for detailed SQL commands" -ForegroundColor White
        Write-Host ""
        Write-Host "4. After manual fixes, stamp the database with the correct version:" -ForegroundColor White
        Write-Host "   alembic stamp head" -ForegroundColor Gray
    }
    
    default {
        Write-Host "Invalid choice. Exiting." -ForegroundColor Red
        exit 1
    }
}

Write-Host ""
Write-Host "=== Script Complete ===" -ForegroundColor Cyan
