# SOAR Mini-Project — Full SOC Stack

Security Orchestration, Automation and Response platform integrating EDR, SIEM, conventional and AI-augmented SOAR, threat intelligence enrichment, and incident management.

## Architecture

```
┌─────────────┐     ┌──────────────────┐     ┌───────────────────────────────────┐
│  Endpoints   │────▶│  Wazuh Manager   │────▶│  SOAR Workflows                   │
│  (EDR Agent) │     │  (SIEM)          │     │                                   │
│  TP5         │     │  :55000 API      │     │  ┌──────────┐  ┌──────────┐       │
└─────────────┘     │  :1514 agents    │     │  │ Shuffle  │  │   n8n    │       │
                     │  :5601 dashboard │     │  │ :3443    │  │  :5678   │       │
                     └────────┬─────────┘     │  │ WF-A     │  │  WF-B    │       │
                              │               │  └────┬─────┘  └────┬─────┘       │
                              │               │       │             │             │
                              │               │  ┌────▼─────────────▼─────┐       │
                              │               │  │     Cortex :9001       │       │
                              │               │  │  OTX · AbuseIPDB      │       │
                              │               │  │  CIRCL · IP-API       │       │
                              │               │  └────────────┬──────────┘       │
                              │               │               │                   │
                              │               │  ┌────────────▼──────────┐       │
                              │  custom-      │  │   TheHive 5 :9000     │       │
                              └──thehive.py──▶│  │   Incident Mgmt      │       │
                                              │  └───────────────────────┘       │
                                              │                                   │
                                              │  ┌───────────────────────┐       │
                                              │  │  Tracecat :3000       │       │
                                              │  │  + Ollama/Qwen (AI)   │       │
                                              │  │  WF-C (AI triage)     │       │
                                              │  └───────────────────────┘       │
                                              └───────────────────────────────────┘
```

## Services & Ports

| Service             | Port   | Purpose                              |
|---------------------|--------|--------------------------------------|
| Wazuh Dashboard     | 5601   | SIEM web interface                   |
| Wazuh API           | 55000  | Wazuh management API                 |
| Wazuh Agent         | 1514   | Agent connection                     |
| TheHive             | 9000   | Incident management                  |
| Cortex              | 9001   | Analyzer/Responder engine            |
| Elasticsearch       | 9201   | Backend for TheHive/Cortex           |
| Shuffle UI          | 3443   | Conventional SOAR (Workflow A)       |
| n8n                 | 5678   | Conventional SOAR (Workflow B)       |
| Tracecat UI         | 3000   | AI-augmented SOAR (Workflow C)       |
| Tracecat API        | 8000   | Tracecat backend API                 |
| Ollama              | 11434  | Local LLM (Qwen 2.5)                |
| Redis               | 6379   | Idempotency / caching               |
| Mailpit UI          | 8025   | Email testing interface              |
| Mailpit SMTP        | 1025   | SMTP server for Mailer responder     |
| S3 Mock             | 9090   | S3-compatible storage (Tracecat)     |

## Attack Scenarios

### Scenario 1 — SSH Brute Force (T1110.001)
**Flow:** Attacker → SSH brute force → Wazuh rule 5763/100100 → Shuffle Workflow A → Cortex enrichment (AbuseIPDB + OTX) → human approval → firewall-drop + TheHive case

### Scenario 2 — Malware Download + C2 (T1204.002, T1105, T1071.001)
**Flow:** User executes malicious file → C2 callback → Wazuh rules 100200/100201 → n8n Workflow B → Cortex enrichment (CIRCL hash + OTX) → TheHive case with IOC qualification

### Scenario 3 — Privilege Escalation (T1136.001, T1078)
**Flow:** Attacker creates rogue account → Wazuh FIM + rules 100300/100301 → Tracecat Workflow C → AI triage (Ollama/Qwen) → human-in-the-loop approval → account disable + TheHive case

## Workflow Patterns (TP2/TP2.5)

Across the 3 workflows, the following resilience patterns are implemented:

| Pattern                | Workflow A (Shuffle) | Workflow B (n8n) | Workflow C (Tracecat) |
|------------------------|:-------------------:|:----------------:|:--------------------:|
| Retries (bounded)      | ✓                   | ✓                |                      |
| Timeout + Deadline     | ✓                   | ✓                |                      |
| Idempotency (SHA-256)  | ✓                   |                  |                      |
| Dead Letter Queue      | ✓                   | ✓                |                      |
| Human Approval         | ✓                   |                  | ✓                    |
| AI Analysis            |                     |                  | ✓                    |

## Quick Start

```bash
# 1. Clone and configure
git clone <repo-url> && cd soar-project
cp .env.example .env
# Edit .env — set your OTX and AbuseIPDB API keys

# 2. Start backend services first
docker compose up -d elasticsearch cassandra s3mock redis
# Wait ~60 seconds for initialization

# 3. Start the full stack
docker compose up -d

# 4. Pull the AI model
docker compose exec ollama ollama pull qwen2.5:1.5b

# 5. Post-setup
# - Create Cortex API key → paste into TheHive application.conf
# - Configure Cortex analyzers (OTX, AbuseIPDB, CIRCL, IP-API)
# - Configure Cortex responders (Mailer, Wazuh firewall-drop)
# - Import Shuffle workflow from workflows/shuffle/
# - Import n8n workflow from workflows/n8n/
# - Deploy Wazuh agents on endpoints
```

## Requirements

- Docker 24+ and Docker Compose v2
- **16 GB RAM minimum** (20 GB recommended)
- 30 GB free disk space
- API keys: AbuseIPDB, AlienVault OTX

## Project Structure

```
soar-project/
├── docker-compose.yml          # Unified stack (19 services)
├── .env.example                # Environment template (copy to .env)
├── .env                        # Environment variables & API keys (not tracked)
├── configs/
│   ├── wazuh/
│   │   └── wazuh_manager/
│   │       ├── ossec.conf              # Wazuh manager config
│   │       └── custom-thehive.py       # Alert forwarding to TheHive
│   ├── thehive/
│   │   └── application.conf            # TheHive config
│   └── cortex/
│       └── application.conf            # Cortex config
├── workflows/
│   ├── shuffle/                        # Workflow A export (JSON)
│   ├── n8n/                            # Workflow B export (JSON)
│   └── tracecat/                       # Workflow C definition (YAML)
├── rules/
│   └── wazuh/
│       └── local_rules.xml             # Custom rules for 3 scenarios
├── scenarios/
│   ├── scenario-1-ssh-bruteforce/      # Attack reproduction steps
│   ├── scenario-2-malware-c2/
│   └── scenario-3-priv-escalation/
├── scripts/
│   ├── 01-start-stack.ps1              # Ordered stack startup
│   ├── 02-configure-cortex.ps1         # Cortex org + user setup
│   ├── 03-configure-thehive.ps1        # TheHive initial setup guide
│   ├── 04-healthcheck.ps1              # Verify all services are healthy
│   └── 05-run-scenarios.ps1            # Attack scenario runner + guide
├── docs/
│   └── bpmn/                           # BPMN 2.0 diagrams (open in bpmn.io)
└── traces/                             # Execution screenshots/logs
```

## MITRE ATT&CK Mapping

| Technique       | ID         | Scenario | Detection                    |
|-----------------|------------|----------|------------------------------|
| Brute Force     | T1110.001  | 1        | Wazuh rule 5763 + 100100    |
| Malicious File  | T1204.002  | 2        | Wazuh FIM + process monitor |
| Ingress Tool    | T1105      | 2        | Wazuh rule 100201           |
| Web Protocols   | T1071.001  | 2        | Wazuh rule 100200           |
| Create Account  | T1136.001  | 3        | Wazuh rule 100300           |
| Valid Accounts  | T1078      | 3        | Wazuh FIM rule 100301       |
