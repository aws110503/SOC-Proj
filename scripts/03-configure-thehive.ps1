# ============================================================
# Step 3: Configure TheHive — initial setup + verify Cortex link
# ============================================================
# Run after TheHive is healthy: .\scripts\03-configure-thehive.ps1

$THEHIVE_URL = "http://localhost:9000"

Write-Host "=== Waiting for TheHive to be ready ===" -ForegroundColor Cyan
$retries = 0
do {
    try { $r = Invoke-WebRequest "$THEHIVE_URL/api/v1/status" -ErrorAction Stop; break }
    catch { $retries++; Start-Sleep 5 }
} while ($retries -lt 36)

if ($retries -ge 36) { Write-Host "TheHive not ready after 3 minutes. Abort." -ForegroundColor Red; exit 1 }
Write-Host "TheHive is up." -ForegroundColor Green

Write-Host "`n=== TheHive first-time setup ===" -ForegroundColor Yellow
Write-Host "1. Open $THEHIVE_URL in your browser"
Write-Host "2. Default credentials: admin@thehive.local / secret"
Write-Host "3. Change the admin password on first login"
Write-Host ""
Write-Host "=== Create an API key for integrations ===" -ForegroundColor Yellow
Write-Host "4. Go to Admin > Users > admin@thehive.local > Create API Key"
Write-Host "5. Copy the API key and update these files:"
Write-Host "   - .env (THEHIVE_API_KEY is not there yet, but workflows reference it)"
Write-Host "   - configs/wazuh/wazuh_manager/ossec.conf (integration > api_key)"
Write-Host ""
Write-Host "=== Verify Cortex connection ===" -ForegroundColor Yellow
Write-Host "6. Go to Admin > Cortex Servers"
Write-Host "   You should see 'local-cortex' connected"
Write-Host "   If not, update configs/thehive/application.conf with the Cortex API key"
Write-Host "   Then: docker compose restart thehive"
Write-Host ""
Write-Host "=== Create alert notification ===" -ForegroundColor Yellow
Write-Host "7. Go to Admin > Notifications > Create"
Write-Host "   Trigger: AnyEvent on Alert"
Write-Host "   Notifier: Webhook to Shuffle (http://shuffle-backend:5001/api/v1/hooks/...)"
Write-Host ""
Write-Host "Next: Import workflows into Shuffle and n8n" -ForegroundColor Yellow
