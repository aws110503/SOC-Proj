# ============================================================
# Step 2: Configure Cortex — create org, user, and API key
# ============================================================
# Run after Cortex is healthy: .\scripts\02-configure-cortex.ps1

$CORTEX_URL = "http://localhost:9001"

Write-Host "=== Waiting for Cortex to be ready ===" -ForegroundColor Cyan
$retries = 0
do {
    try { $r = Invoke-RestMethod "$CORTEX_URL/api/status" -ErrorAction Stop; break }
    catch { $retries++; Start-Sleep 5 }
} while ($retries -lt 24)

if ($retries -ge 24) { Write-Host "Cortex not ready after 2 minutes. Abort." -ForegroundColor Red; exit 1 }

# Step 1: Create the organization
Write-Host "`n=== Creating Cortex organization ===" -ForegroundColor Cyan
$org = @{ name = "soar-project"; description = "SOAR Mini-Project" } | ConvertTo-Json
try {
    Invoke-RestMethod "$CORTEX_URL/api/organization" -Method Post -Body $org -ContentType "application/json"
    Write-Host "Organization created." -ForegroundColor Green
} catch {
    Write-Host "Organization may already exist, continuing..." -ForegroundColor Yellow
}

# Step 2: Create the admin user
Write-Host "`n=== Creating Cortex admin user ===" -ForegroundColor Cyan
$user = @{
    login = "admin"
    name = "SOC Admin"
    roles = @("superadmin")
    organization = "soar-project"
    password = "admin123"
} | ConvertTo-Json
try {
    Invoke-RestMethod "$CORTEX_URL/api/user" -Method Post -Body $user -ContentType "application/json"
    Write-Host "Admin user created." -ForegroundColor Green
} catch {
    Write-Host "Admin user may already exist, continuing..." -ForegroundColor Yellow
}

Write-Host "`n=== Next steps (manual in Cortex UI at $CORTEX_URL) ===" -ForegroundColor Yellow
Write-Host "1. Log in: admin / admin123"
Write-Host "2. Go to Organization > Analyzers, enable:"
Write-Host "   - AbuseIPDB_1_0  (paste your API key)"
Write-Host "   - OTXQuery_1_0   (paste your API key)"
Write-Host "   - CIRCLHashlookup_1_1"
Write-Host "   - Abuse_Finder_3_0"
Write-Host "3. Go to Organization > Responders, enable:"
Write-Host "   - Mailer_1_0     (SMTP: mailpit:1025, no auth)"
Write-Host "4. Create an API key for TheHive integration:"
Write-Host "   Organization > Users > admin > Create API Key"
Write-Host "   Copy the key and update configs/thehive/application.conf"
Write-Host ""
Write-Host "Next: Run .\scripts\03-configure-thehive.ps1" -ForegroundColor Yellow
