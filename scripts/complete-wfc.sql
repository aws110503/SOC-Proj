-- Complete WF-C: Add missing steps 4, 5, 6, 4b, 5b
-- Run: docker compose exec -T tracecat-db psql -U tracecat -d tracecat < scripts/complete-wfc.sql
SET app.rls_bypass = 'on';

-- Update workflow title
UPDATE workflow
SET title = 'WF-C: Privilege Escalation - AI Triage & Containment',
    description = 'Receives Wazuh alerts for privilege escalation. AI model analyzes context and produces structured verdict. Human analyst reviews before containment.'
WHERE id = '3bac1feb-b64a-4d5b-b8ad-e1e11be6aad1';

-- Step 4: Verdict Decision
INSERT INTO action (id, workspace_id, type, title, description, status, inputs, control_flow, workflow_id, is_interactive, position_x, position_y, upstream_edges)
VALUES (
  'a4000000-0000-4000-a000-000000000004',
  '6690e59b-3642-45f8-b003-ac33df166a63',
  'core.transform.reshape',
  '4. Verdict Decision',
  'Route based on AI verdict: malicious/suspicious goes to human approval, benign goes to log only.',
  'offline',
  '{"value": {"verdict": "${{ ACTIONS.3_parse_ai_verdict.result.ai_response }}", "is_malicious": true}}',
  '{"run_if": null, "tunnel": null, "for_each": null, "wait_until": null, "environment": null, "mask_output": false, "start_delay": 0.0, "retry_policy": {"timeout": 300, "retry_until": null, "max_attempts": 1}, "join_strategy": "all", "unsafe_disable_secret_error_withholding": false}',
  '3bac1feb-b64a-4d5b-b8ad-e1e11be6aad1',
  false, 0.0, 400.0,
  '[{"source_id": "b4c1d6bd-f34a-4a02-924d-ff421e3708a9", "source_type": "udf"}]'
);

-- Step 5: Human Approval
INSERT INTO action (id, workspace_id, type, title, description, status, inputs, control_flow, workflow_id, is_interactive, position_x, position_y, upstream_edges)
VALUES (
  'a5000000-0000-4000-a000-000000000005',
  '6690e59b-3642-45f8-b003-ac33df166a63',
  'core.transform.reshape',
  '5. Human Approval (SOC Analyst)',
  'Present AI analysis to human analyst for review before containment. Pattern: human-in-the-loop.',
  'offline',
  '{"value": {"approval_request": "AI recommends containment for privilege escalation", "ai_verdict": "${{ ACTIONS.4_verdict_decision.result.verdict }}", "status": "pending_approval"}}',
  '{"run_if": null, "tunnel": null, "for_each": null, "wait_until": null, "environment": null, "mask_output": false, "start_delay": 0.0, "retry_policy": {"timeout": 600, "retry_until": null, "max_attempts": 1}, "join_strategy": "all", "unsafe_disable_secret_error_withholding": false}',
  '3bac1feb-b64a-4d5b-b8ad-e1e11be6aad1',
  true, 0.0, 550.0,
  '[{"source_id": "a4000000-0000-4000-a000-000000000004", "source_type": "udf"}]'
);

-- Step 6: Execute Containment
INSERT INTO action (id, workspace_id, type, title, description, status, inputs, control_flow, workflow_id, is_interactive, position_x, position_y, upstream_edges)
VALUES (
  'a6000000-0000-4000-a000-000000000006',
  '6690e59b-3642-45f8-b003-ac33df166a63',
  'core.http.request',
  '6. Execute Containment',
  'Disable or lock the suspicious account via Wazuh active response.',
  'offline',
  '{"url": "https://wazuh-manager:55000/active-response", "method": "PUT", "headers": {"Content-Type": "application/json"}, "payload": {"command": "disable-account0", "arguments": ["suspicious-user"]}}',
  '{"run_if": null, "tunnel": null, "for_each": null, "wait_until": null, "environment": null, "mask_output": false, "start_delay": 0.0, "retry_policy": {"timeout": 300, "retry_until": null, "max_attempts": 1}, "join_strategy": "all", "unsafe_disable_secret_error_withholding": false}',
  '3bac1feb-b64a-4d5b-b8ad-e1e11be6aad1',
  false, 0.0, 700.0,
  '[{"source_id": "a5000000-0000-4000-a000-000000000005", "source_type": "udf"}]'
);

-- Rewire step 7 (TheHive) to come after step 6 instead of step 3
UPDATE action
SET upstream_edges = '[{"source_id": "a6000000-0000-4000-a000-000000000006", "source_type": "udf"}]'::jsonb,
    position_y = 850.0
WHERE id = 'f35f148e-1331-49a0-ab5a-79e7c4af6c07';

-- Step 4b: Log Benign
INSERT INTO action (id, workspace_id, type, title, description, status, inputs, control_flow, workflow_id, is_interactive, position_x, position_y, upstream_edges)
VALUES (
  'a4b00000-0000-4000-a000-00000000004b',
  '6690e59b-3642-45f8-b003-ac33df166a63',
  'core.transform.reshape',
  '4b. Log Benign',
  'AI classified as benign. Log for audit trail, no action taken.',
  'offline',
  '{"value": {"status": "benign_dismissed", "ai_verdict": "benign", "note": "No containment needed."}}',
  '{"run_if": null, "tunnel": null, "for_each": null, "wait_until": null, "environment": null, "mask_output": false, "start_delay": 0.0, "retry_policy": {"timeout": 300, "retry_until": null, "max_attempts": 1}, "join_strategy": "all", "unsafe_disable_secret_error_withholding": false}',
  '3bac1feb-b64a-4d5b-b8ad-e1e11be6aad1',
  false, 350.0, 400.0,
  '[{"source_id": "b4c1d6bd-f34a-4a02-924d-ff421e3708a9", "source_type": "udf"}]'
);

-- Step 5b: Log Rejected
INSERT INTO action (id, workspace_id, type, title, description, status, inputs, control_flow, workflow_id, is_interactive, position_x, position_y, upstream_edges)
VALUES (
  'a5b00000-0000-4000-a000-00000000005b',
  '6690e59b-3642-45f8-b003-ac33df166a63',
  'core.transform.reshape',
  '5b. Log Rejected',
  'Human analyst rejected the AI recommendation. Alert logged for review.',
  'offline',
  '{"value": {"status": "analyst_rejected", "note": "Analyst overrode AI recommendation."}}',
  '{"run_if": null, "tunnel": null, "for_each": null, "wait_until": null, "environment": null, "mask_output": false, "start_delay": 0.0, "retry_policy": {"timeout": 300, "retry_until": null, "max_attempts": 1}, "join_strategy": "all", "unsafe_disable_secret_error_withholding": false}',
  '3bac1feb-b64a-4d5b-b8ad-e1e11be6aad1',
  false, 350.0, 550.0,
  '[{"source_id": "a5000000-0000-4000-a000-000000000005", "source_type": "udf"}]'
);

-- Done: 9 actions total (steps 1,2,3,4,4b,5,5b,6,7)
