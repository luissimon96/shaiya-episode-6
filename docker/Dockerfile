# Build image for Shaiya Episode 6 SQL Server
FROM mcr.microsoft.com/mssql/server:2019-latest

# Set environment variables
ENV ACCEPT_EULA=Y
ENV SA_PASSWORD=Shaiya@123456
ENV MSSQL_PID=Express

# Install bash and other utilities
RUN apt-get update && apt-get install -y bash dos2unix && rm -rf /var/lib/apt/lists/*

# Copy initialization scripts
COPY init.sh /var/opt/mssql/init.sh
COPY entrypoint.sh /var/opt/mssql/entrypoint.sh

# Copy SQL scripts to init directory
COPY sql/* /var/opt/mssql/sql/

# Fix line endings and permissions
RUN dos2unix /var/opt/mssql/init.sh && \
    dos2unix /var/opt/mssql/entrypoint.sh && \
    sed -i 's/\r$//' /var/opt/mssql/init.sh && \
    sed -i 's/\r$//' /var/opt/mssql/entrypoint.sh && \
    chmod +x /var/opt/mssql/init.sh && \
    chmod +x /var/opt/mssql/entrypoint.sh && \
    chmod +x /var/opt/mssql/sql/* 2>/dev/null || true

# Set custom entrypoint
ENTRYPOINT ["/var/opt/mssql/entrypoint.sh"]
CMD ["/opt/mssql/bin/sqlservr"]
