# Scenario 1 — SSH Brute Force

**MITRE ATT&CK:** T1110.001 — Brute Force: Password Guessing

## Overview

An attacker performs repeated SSH login attempts against a monitored endpoint.
Wazuh detects the pattern (rule 5763 → custom rule 100100), forwards the alert
to Shuffle Workflow A, which enriches the source IP, requests human approval,
then blocks the IP and creates a TheHive case.

## Attack Chain

```
Attacker ──SSH brute force──▶ Endpoint (Wazuh Agent)
                                   │
                              Wazuh rule 5763 (5 failures)
                              Wazuh rule 100100 (10 failures in 2 min)
                                   │
                              custom-thehive.py ──▶ TheHive alert
                              Webhook ──▶ Shuffle Workflow A
                                   │
                              Idempotency check (Redis)
                              Enrich IP (AbuseIPDB + OTX)
                              Human approval (10 min)
                              Block IP (firewall-drop)
                              Create TheHive case
```

## Reproduction Steps

### Prerequisites
- Stack running (`docker compose up -d`)
- Wazuh agent enrolled on a target endpoint
- Shuffle Workflow A imported and activated
- Cortex analyzers configured (AbuseIPDB, OTX)

### Step 1 — Simulate the attack

From the attacker machine (or a separate container):

```bash
# Install hydra (brute force tool)
apt-get update && apt-get install -y hydra

# Create a password list
echo -e "password\n123456\nadmin\nroot\nletmein\nqwerty\n123456789\npassword1\niloveyou\nsunshine\nprincess\nfootball" > passwords.txt

# Launch SSH brute force against the target
hydra -l root -P passwords.txt ssh://<TARGET_IP> -t 4 -V
```

Alternative (without hydra):

```bash
# Rapid SSH login failures using a loop
for i in $(seq 1 15); do
  sshpass -p "wrongpassword$i" ssh -o StrictHostKeyChecking=no root@<TARGET_IP> 2>/dev/null
  sleep 0.5
done
```

### Step 2 — Verify Wazuh detection

```bash
# Check Wazuh manager logs for rule 5763 / 100100
docker compose exec wazuh-manager cat /var/ossec/logs/alerts/alerts.json | \
  jq 'select(.rule.id == "5763" or .rule.id == "100100")'

# Or via Wazuh API
curl -k -u wazuh-wui:$WAZUH_API_PASSWORD \
  "https://localhost:55000/alerts?q=rule.id=100100" | jq
```

### Step 3 — Verify workflow execution

1. **Shuffle UI** (http://localhost:3443) — check workflow execution history
2. **Redis** — verify idempotency key was created:
   ```bash
   docker compose exec redis redis-cli KEYS "soar:idem:*"
   ```
3. **Cortex** (http://localhost:9001) — check analyzer job history
4. **Approve** the IP block in Shuffle when prompted

### Step 4 — Verify containment

```bash
# Check that the IP was blocked via iptables on the agent
docker compose exec wazuh-manager \
  /var/ossec/bin/agent_control -l  # list agents

# Verify the firewall rule on the agent endpoint
iptables -L INPUT -n | grep <ATTACKER_IP>
```

### Step 5 — Verify TheHive case

1. Open TheHive (http://localhost:9000)
2. Find the case titled `[WF-A] SSH Brute Force from <ATTACKER_IP>`
3. Verify: tags include `mitre:T1110.001`, observables include the source IP

## Expected Evidence (for traces/)

- [ ] Screenshot: Wazuh dashboard showing rule 100100 alert
- [ ] Screenshot: Shuffle workflow execution (all steps green)
- [ ] Screenshot: Cortex AbuseIPDB + OTX analyzer reports
- [ ] Screenshot: Shuffle human approval prompt
- [ ] Screenshot: TheHive case with observables and MITRE mapping
- [ ] Log extract: `alerts.json` entry for rule 100100
