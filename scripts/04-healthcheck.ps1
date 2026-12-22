# ============================================================
# Step 4: Verify all services are healthy
# ============================================================
# Run after stack is up: .\scripts\04-healthcheck.ps1

$services = @(
    @{ Name = "Wazuh Indexer";   URL = "http://localhost:9200";  Check = "opensearch" },
    @{ Name = "Wazuh Manager";   URL = "https://localhost:55000"; Check = "data";  SkipSSL = $true },
    @{ Name = "Wazuh Dashboard"; URL = "http://localhost:5601";  Check = "" },
    @{ Name = "Elasticsearch";   URL = "http://localhost:9201";  Check = "soar-es" },
    @{ Name = "TheHive";         URL = "http://localhost:9000";  Check = "" },
    @{ Name = "Cortex";          URL = "http://localhost:9001";  Check = "" },
    @{ Name = "Shuffle Frontend";URL = "http://localhost:3443";  Check = "" },
    @{ Name = "Shuffle Backend"; URL = "http://localhost:5001";  Check = "" },
    @{ Name = "n8n";             URL = "http://localhost:5678";  Check = "" },
    @{ Name = "Tracecat API";    URL = "http://localhost:8000";  Check = "" },
    @{ Name = "Tracecat UI";     URL = "http://localhost:3000";  Check = "" },
    @{ Name = "Ollama";          URL = "http://localhost:11434"; Check = "Ollama" },
    @{ Name = "Redis";           Port = 6379 },
    @{ Name = "Cassandra";       Port = 9042 },
    @{ Name = "S3 Mock";         URL = "http://localhost:9090";  Check = "" },
    @{ Name = "Mailpit";         URL = "http://localhost:8025";  Check = "" }
)

Write-Host "=== SOC Stack Health Check ===" -ForegroundColor Cyan
Write-Host ""

$passed = 0
$failed = 0

foreach ($svc in $services) {
    $status = "FAIL"
    $detail = ""

    if ($svc.URL) {
        try {
            $params = @{ Uri = $svc.URL; TimeoutSec = 5; ErrorAction = "Stop"; UseBasicParsing = $true }
            if ($svc.SkipSSL) {
                try { [System.Net.ServicePointManager]::ServerCertificateValidationCallback = { $true } } catch {}
            }
            $resp = Invoke-WebRequest @params
            if ($svc.Check -and $resp.Content -notmatch $svc.Check) {
                $detail = "(unexpected response)"
            } else {
                $status = "OK"
                $detail = "HTTP $($resp.StatusCode)"
            }
        } catch {
            $detail = $_.Exception.Message -replace '\r?\n.*',''
            if ($detail.Length -gt 60) { $detail = $detail.Substring(0, 60) + "..." }
        }
    } elseif ($svc.Port) {
        try {
            $tcp = New-Object System.Net.Sockets.TcpClient
            $tcp.Connect("localhost", $svc.Port)
            $tcp.Close()
            $status = "OK"
            $detail = "port $($svc.Port) open"
        } catch {
            $detail = "port $($svc.Port) closed"
        }
    }

    if ($status -eq "OK") {
        Write-Host "  [OK]   $($svc.Name) — $detail" -ForegroundColor Green
        $passed++
    } else {
        Write-Host "  [FAIL] $($svc.Name) — $detail" -ForegroundColor Red
        $failed++
    }
}

Write-Host ""
Write-Host "=== Result: $passed passed, $failed failed ===" -ForegroundColor $(if ($failed -eq 0) { "Green" } else { "Yellow" })

if ($failed -gt 0) {
    Write-Host ""
    Write-Host "Check failing services with: docker compose logs <service-name>" -ForegroundColor Yellow
}
