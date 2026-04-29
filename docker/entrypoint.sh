#!/bin/bash

# Shaiya Episode 6 SQL Server - Container Entrypoint
# This script starts SQL Server and runs init.sh only on first boot

set -e

# Flag file to track if initialization has already been done
INIT_FLAG="/var/opt/mssql/.shaiya_initialized"

# Start SQL Server in the background
/opt/mssql/bin/sqlservr &
SERVER_PID=$!

# Wait for SQL Server to be ready
echo "⏳ Waiting for SQL Server to start..."
sleep 10

# Run initialization scripts only on first boot
if [ ! -f "$INIT_FLAG" ]; then
    echo "🔧 Running initialization scripts..."
    /var/opt/mssql/init.sh
    
    # Create flag file to prevent re-running on restarts
    touch "$INIT_FLAG"
    echo "✅ Initialization complete"
else
    echo "✅ SQL Server already initialized (skipping init scripts)"
fi

# Keep the container running
wait $SERVER_PID
