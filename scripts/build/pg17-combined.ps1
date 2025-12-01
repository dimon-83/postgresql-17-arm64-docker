$ErrorActionPreference = "Stop"
docker build -t pg17-combined:latest -f docker/pg17-combined/Dockerfile .
