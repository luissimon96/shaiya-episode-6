#!/bin/bash

# Shaiya Episode 6 SQL Server - Database Initialization
# This script polls for SQL Server readiness, then executes all SQL scripts in order

set -e

SQLCMD="/opt/mssql-tools18/bin/sqlcmd"
SERVER_NAME="localhost,1433"
SA_USER="sa"
SA_PASSWORD="${MSSQL_SA_PASSWORD:-Shaiya@123456}"
MAX_RETRIES=60
RETRY_DELAY=2

echo "🔍 Checking SQL Server connection..."

# Poll for SQL Server readiness
for ((i = 1; i <= MAX_RETRIES; i++)); do
    if $SQLCMD -S "$SERVER_NAME" -U "$SA_USER" -P "$SA_PASSWORD" -Q "SELECT 1" -No 2>/dev/null; then
        echo "✅ SQL Server is ready"
        break
    fi
    
    if [ $i -eq $MAX_RETRIES ]; then
        echo "❌ SQL Server failed to start after $((MAX_RETRIES * RETRY_DELAY)) seconds"
        exit 1
    fi
    
    echo "⏳ Attempt $i/$MAX_RETRIES - Waiting for SQL Server..."
    sleep $RETRY_DELAY
done

# Execute all SQL scripts in order
echo "📋 Running SQL initialization scripts..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

for sql_file in /var/opt/mssql/sql/*.sql; do
    if [ -f "$sql_file" ]; then
        filename=$(basename "$sql_file")
        echo "▶️  $filename..."
        
        if $SQLCMD -S "$SERVER_NAME" -U "$SA_USER" -P "$SA_PASSWORD" -i "$sql_file" -No > /tmp/sql_output.log 2>&1; then
            echo "   ✅ Done"
        else
            echo "   ❌ Failed"
            cat /tmp/sql_output.log
            exit 1
        fi
    fi
done

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ All initialization scripts completed successfully"
