# TheHive Cases + Workflow Imports — Trace Log (2026-12-23)

## TheHive Cases Created (via API)

### Case #4: [WF-A] SSH Brute Force from 192.168.100.50
- **Severity:** 2 (Medium) | **TLP:** 2 | **Tags:** 6
- **Observables:** Source IP (192.168.100.50), hostname (victim-endpoint)
- **Patterns:** Retries, Timeout, Idempotency, Human Approval, DLQ
- **MITRE:** T1110.001

### Case #5: [WF-B] Malware/C2 Detected on victim-endpoint
- **Severity:** 3 (High) | **TLP:** 2 | **Tags:** 9
- **Observables:** C2 IP (10.0.0.99), malware hash (SHA-256), hostname
- **Patterns:** Retries, Timeout, DLQ
- **MITRE:** T1204.002, T1105, T1071.001

### Case #6: [WF-C] Privilege Escalation on victim-endpoint — AI Triage
- **Severity:** 3 (High) | **TLP:** 2 | **Tags:** 9
- **Observables:** backdoor-admin account, /etc/passwd, hostname
- **Patterns:** AI Analysis, Human-in-the-Loop
- **MITRE:** T1136.001, T1078

## Workflow Imports

### Shuffle — WF-A: SSH Brute Force (already imported)
- **Status:** Present in Shuffle (4 actions)
- **Webhook path:** /wf-a-ssh-bruteforce

### n8n — WF-B: Malware C2 Hash & IP Enrichment
- **Status:** Imported via CLI
- **ID:** RW9PlPyWSYXhNYzx
- **Nodes:** 11 (webhook, extract, branch, 2× Cortex enrichment, merge, decision, TheHive case, observables, discard, DLQ)

### Tracecat — WF-C: AI Triage (pending UI import)
- **Status:** Workflow YAML ready at workflows/tracecat/workflow-c-ai-triage.yaml
- **Needs:** Manual creation via Tracecat UI at http://localhost:3000
