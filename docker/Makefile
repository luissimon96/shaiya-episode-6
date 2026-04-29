# Convenience shortcuts for Docker operations

.PHONY: help up down logs shell build clean reset test

help:
	@echo "Shaiya Docker Makefile - Available commands:"
	@echo ""
	@echo "  make up         - Start SQL Server container"
	@echo "  make down       - Stop SQL Server container"
	@echo "  make logs       - View container logs (follow)"
	@echo "  make shell      - Open interactive SQL shell"
	@echo "  make build      - Rebuild image"
	@echo "  make clean      - Stop and remove container"
	@echo "  make reset      - Stop, remove container, delete data"
	@echo "  make test       - Test database connection"
	@echo "  make status     - Show container status"

up:
	docker compose up -d
	@echo "✅ Container started"

down:
	docker compose down
	@echo "✅ Container stopped"

logs:
	docker logs shaiya-sqlserver -f

shell:
	docker exec -it shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
		-S localhost,1433 -U sa -P Shaiya@123456

build:
	docker compose up -d --build
	@echo "✅ Image rebuilt and container started"

clean:
	docker compose down
	docker rmi shaiya-episode-6-sqlserver || true
	@echo "✅ Cleaned up"

reset:
	docker compose down -v
	docker rmi shaiya-episode-6-sqlserver || true
	docker compose up -d --build
	@echo "✅ Reset complete - data deleted, image rebuilt"

test:
	docker exec shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
		-S localhost,1433 -U sa -P Shaiya@123456 \
		-Q "SELECT COUNT(*) as UserCount FROM PS_UserData.dbo.Users_Master; SELECT COUNT(*) as CharCount FROM PS_GameData.dbo.Chars;" || echo "❌ Connection failed"

status:
	@docker ps | grep shaiya-sqlserver || echo "Container not running"
	@echo ""
	@docker stats --no-stream shaiya-sqlserver 2>/dev/null || echo "No stats available"
