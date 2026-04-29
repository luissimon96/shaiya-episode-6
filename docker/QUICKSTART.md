# ⚡ Docker Quick Reference

Fast lookup for common Docker commands.

## Start / Stop

```bash
# Start
cd docker && docker compose up -d

# Stop
docker compose down

# Stop + delete data
docker compose down -v

# Restart
docker compose restart
```

## Status

```bash
# Check if running
docker ps | grep shaiya-sqlserver

# View logs
docker logs shaiya-sqlserver -f

# Resource usage
docker stats shaiya-sqlserver
```

## SQL Access

```bash
# Interactive shell
docker exec -it shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost,1433 -U sa -P Shaiya@123456

# Single query
docker exec shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost,1433 -U sa -P Shaiya@123456 \
  -Q "SELECT @@VERSION"
```

## Troubleshooting

```bash
# Full logs
docker logs shaiya-sqlserver

# Check volume
docker volume inspect shaiya_sqldata

# Test connection
docker exec shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost,1433 -U sa -P Shaiya@123456 \
  -Q "SELECT 1"
```

## Configuration

```bash
# Copy example config
cp .env.example .env

# Edit and customize
# Then restart:
docker compose down
docker compose up -d --build
```
