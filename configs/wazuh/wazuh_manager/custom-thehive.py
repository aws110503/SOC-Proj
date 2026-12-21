#!/usr/bin/env python3
"""
Wazuh integration: forward high-severity alerts to TheHive as alerts.
Based on TP5 — Wazuh-to-TheHive integration via custom-thehive.
"""

import json
import sys
import os
import hashlib
from datetime import datetime

try:
    import requests
    from requests.auth import AuthBase
except ImportError:
    print("requests not installed", file=sys.stderr)
    sys.exit(1)


THEHIVE_URL = os.environ.get("THEHIVE_URL", "http://thehive:9000")
THEHIVE_API_KEY = ""  # Set via ossec.conf <api_key>
ALERT_FILE = ""
HOOK_URL = ""


class BearerAuth(AuthBase):
    def __init__(self, token):
        self.token = token

    def __call__(self, r):
        r.headers["Authorization"] = f"Bearer {self.token}"
        return r


def parse_args():
    global ALERT_FILE, THEHIVE_API_KEY, HOOK_URL
    ALERT_FILE = sys.argv[1]
    THEHIVE_API_KEY = sys.argv[2]
    HOOK_URL = sys.argv[3]


def load_alert():
    with open(ALERT_FILE) as f:
        return json.load(f)


def build_thehive_alert(wazuh_alert):
    rule = wazuh_alert.get("rule", {})
    agent = wazuh_alert.get("agent", {})
    data = wazuh_alert.get("data", {})
    mitre = rule.get("mitre", {})

    source_ip = data.get("srcip", wazuh_alert.get("data", {}).get("src_ip", "unknown"))
    alert_id = wazuh_alert.get("id", "unknown")
    unique = hashlib.sha256(f"{alert_id}-{rule.get('id', '')}".encode()).hexdigest()[:12]

    tags = ["wazuh", f"agent:{agent.get('name', 'unknown')}"]
    if mitre.get("id"):
        for tid in mitre["id"] if isinstance(mitre["id"], list) else [mitre["id"]]:
            tags.append(f"mitre:{tid}")
    for group in rule.get("groups", []):
        if group.startswith("soar-scenario"):
            tags.append(group)

    observables = []
    if source_ip and source_ip != "unknown":
        observables.append({
            "dataType": "ip",
            "data": source_ip,
            "message": "Source IP from Wazuh alert",
            "tags": tags,
        })

    return {
        "type": "wazuh-alert",
        "source": f"wazuh-{agent.get('name', 'unknown')}",
        "sourceRef": f"wazuh-{unique}",
        "title": f"[Wazuh Rule {rule.get('id', '?')}] {rule.get('description', 'No description')}",
        "description": (
            f"**Agent:** {agent.get('name', '?')} ({agent.get('id', '?')})\n"
            f"**Rule:** {rule.get('id', '?')} — Level {rule.get('level', '?')}\n"
            f"**Description:** {rule.get('description', 'N/A')}\n"
            f"**MITRE:** {', '.join(mitre.get('id', [])) if isinstance(mitre.get('id'), list) else mitre.get('id', 'N/A')}\n"
            f"**Full log:** ```{wazuh_alert.get('full_log', 'N/A')}```"
        ),
        "severity": min(3, max(1, (rule.get("level", 5) - 3) // 3)),
        "date": int(datetime.strptime(
            wazuh_alert.get("timestamp", datetime.now().isoformat())[:19],
            "%Y-%m-%dT%H:%M:%S"
        ).timestamp() * 1000),
        "tags": tags,
        "tlp": 2,
        "pap": 2,
        "observables": observables,
    }


def send_to_thehive(alert_body):
    url = f"{HOOK_URL}/api/v1/alert"
    resp = requests.post(
        url,
        json=alert_body,
        auth=BearerAuth(THEHIVE_API_KEY),
        headers={"Content-Type": "application/json"},
        timeout=10,
    )
    if resp.status_code not in (200, 201):
        print(f"TheHive error {resp.status_code}: {resp.text}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    try:
        parse_args()
        wazuh_alert = load_alert()
        thehive_alert = build_thehive_alert(wazuh_alert)
        send_to_thehive(thehive_alert)
    except Exception as e:
        print(f"custom-thehive error: {e}", file=sys.stderr)
        sys.exit(1)
