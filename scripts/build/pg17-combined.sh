#!/usr/bin/env bash
set -euo pipefail
docker build -t pg17-combined:latest -f docker/pg17-combined/Dockerfile .
