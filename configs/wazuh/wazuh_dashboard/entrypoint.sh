#!/bin/bash
# Remove the security dashboards plugin (indexer has security disabled)
if [ -d /usr/share/wazuh-dashboard/plugins/securityDashboards ]; then
  /usr/share/wazuh-dashboard/bin/opensearch-dashboards-plugin remove securityDashboards --allow-root 2>/dev/null
fi
exec /entrypoint.sh "$@"
