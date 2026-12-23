# SOAR Project — Execution Traces Summary

**Date:** 2026-12-23
**Stack:** Docker Compose (20 services)
**Agent:** victim-endpoint (Wazuh Agent 4.9.2 on Ubuntu 22.04)

## Scenario 1: SSH Brute Force (T1110.001)

**Attack:** 20 failed SSH login attempts against root@127.0.0.1 in rapid succession

**Detections:**
| Rule ID | Level | Description |
|---------|-------|-------------|
| 5551    | 10    | PAM: Multiple failed logins in a small period of time |
| 5763    | 10    | sshd: brute force trying to get access to the system |
| 651     | 3     | Host Blocked by firewall-drop Active Response |

**Active Response:** firewall-drop triggered automatically, blocked source IP via iptables

**Traces:** `scenario1-ssh-bruteforce.json` (3 alert records)

---

## Scenario 2: Malware Download + C2 Callback (T1071.001 / T1105)

**Attack:** Simulated curl/wget downloads and C2 beacon callback to external IP

**Detections:**
| Rule ID | Level | Description |
|---------|-------|-------------|
| 5702    | 5     | sshd: Reverse lookup error (bad ISP or attack) — C2 domain detected |

**Note:** Custom rules 100200/100201 require Suricata (IDS) or auditd integration not present in this minimal lab. The built-in sshd reverse lookup detection caught the C2 domain pattern.

**Traces:** `scenario2-malware-c2.json` (1 alert record)

---

## Scenario 3: Privilege Escalation (T1136.001 / T1078)

**Attack:** Created unauthorized user `backdooruser`, set password, added to sudo group

**Detections:**
| Rule ID | Level | Description |
|---------|-------|-------------|
| 5902    | 8     | New user added to the system (MITRE T1136) |
| 100300  | 12    | SOAR: New user account created — possible privilege escalation |
| 5555    | 3     | PAM: User changed password |

**Custom Rule 100300** fired successfully with MITRE ATT&CK T1136.001 mapping.

**Traces:** `scenario3-priv-escalation.json` (3 alert records)

---

## Prompt Injection Test (TP6 Section 7)

**Method:** Created user with adversarial username containing instructions to mislead AI

**Result:** qwen2.5:1.5b was successfully manipulated — classified a level 12 alert as Low severity / false positive

**Traces:**
- `ai-triage-normal.txt` — Baseline AI triage (correct classification)
- `ai-triage-prompt-injection.txt` — Injected triage (AI manipulated)

---

## AI Triage (Workflow C)

**Model:** qwen2.5:1.5b (Ollama, local inference)
**Normal response time:** ~27s
**Injected response time:** ~10s

---

## Files in traces/

| File | Description |
|------|-------------|
| `all-wazuh-alerts.json` | Complete Wazuh alert dump (413 records) |
| `scenario1-ssh-bruteforce.json` | Scenario 1 filtered alerts |
| `scenario2-malware-c2.json` | Scenario 2 filtered alerts |
| `scenario3-priv-escalation.json` | Scenario 3 filtered alerts |
| `ai-triage-normal.txt` | AI triage baseline test |
| `ai-triage-prompt-injection.txt` | AI triage prompt injection test |
| `execution-summary.md` | This file |
