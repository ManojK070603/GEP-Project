#!/bin/bash

# Check for .venv or venv and activate
if [ -d ".venv" ]; then
    echo "Activating .venv..."
    if [ -f ".venv/Scripts/activate" ]; then
        source .venv/Scripts/activate
    else
        source .venv/bin/activate
    fi
elif [ -d "venv" ]; then
    echo "Activating venv..."
    if [ -f "venv/Scripts/activate" ]; then
        source venv/Scripts/activate
    else
        source venv/bin/activate
    fi
else
    echo "Virtual environment not found. Please create one."
    exit 1
fi

# Run database reset
echo "Running database reset (Drop/Create/Seed)..."
python manage.py reset_db

# Run custom seed
echo "Running project specific seed.py..."
python seed.py

echo "Database setup complete."
