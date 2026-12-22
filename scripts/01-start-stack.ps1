# ============================================================
# Step 1: Start the SOC stack in correct order
# ============================================================
# Run from the project root: .\scripts\01-start-stack.ps1

Write-Host "=== Starting backend services ===" -ForegroundColor Cyan
docker compose up -d elasticsearch cassandra minio redis
Write-Host "Waiting 60s for backends to initialize..." -ForegroundColor Yellow
Start-Sleep -Seconds 60

Write-Host "`n=== Starting Wazuh stack ===" -ForegroundColor Cyan
docker compose up -d wazuh-indexer
Start-Sleep -Seconds 30
docker compose up -d wazuh-manager wazuh-dashboard

Write-Host "`n=== Starting incident management ===" -ForegroundColor Cyan
docker compose up -d cortex thehive

Write-Host "`n=== Starting SOAR platforms ===" -ForegroundColor Cyan
docker compose up -d shuffle-opensearch
Start-Sleep -Seconds 20
docker compose up -d shuffle-backend shuffle-frontend shuffle-orborus
docker compose up -d n8n

Write-Host "`n=== Starting AI-augmented SOAR ===" -ForegroundColor Cyan
docker compose up -d tracecat-db
Start-Sleep -Seconds 10
docker compose up -d tracecat-temporal ollama
Start-Sleep -Seconds 15
docker compose up -d tracecat-api tracecat-worker tracecat-ui

Write-Host "`n=== Starting supporting services ===" -ForegroundColor Cyan
docker compose up -d mailpit

Write-Host "`n=== Pulling Ollama model ===" -ForegroundColor Cyan
docker compose exec ollama ollama pull qwen2.5:7b

Write-Host "`n=== Stack startup complete ===" -ForegroundColor Green
Write-Host "Service URLs:"
Write-Host "  Wazuh Dashboard:  http://localhost:5601"
Write-Host "  TheHive:          http://localhost:9000"
Write-Host "  Cortex:           http://localhost:9001"
Write-Host "  Shuffle:          http://localhost:3443"
Write-Host "  n8n:              http://localhost:5678"
Write-Host "  Tracecat:         http://localhost:3000"
Write-Host "  Mailpit:          http://localhost:8025"
Write-Host ""
Write-Host "Next: Run .\scripts\02-configure-cortex.ps1" -ForegroundColor Yellow
