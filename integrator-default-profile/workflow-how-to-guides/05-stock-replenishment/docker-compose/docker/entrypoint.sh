#!/usr/bin/env bash
# Copyright (c) 2026, Choreo Labs LLC. (https://choreolabs.com).
#
# Choreo Labs licenses this file to you under the Apache License,
# Version 2.0 (the "License"); you may not use this file except
# in compliance with the License.
# You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing,
# software distributed under the License is distributed on an
# "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
# KIND, either express or implied.  See the License for the
# specific language governing permissions and limitations
# under the License.

# Runs a Ballerina service with its mounted Config.toml. With ICP_SECRET_FILE set, it first waits for the
# Integration Control Plane secret (minted by icp-seed on first start) and adds the ICP bridge settings.
set -euo pipefail
FILES=/app/config/Config.toml

if [ -n "${ICP_SECRET_FILE:-}" ]; then
    echo "[entrypoint] waiting for the ICP secret at ${ICP_SECRET_FILE}"
    for _ in $(seq 1 120); do [ -s "$ICP_SECRET_FILE" ] && break; sleep 5; done
    [ -s "$ICP_SECRET_FILE" ] || { echo "[entrypoint] no ICP secret after 10 minutes; check: docker compose logs icp-seed" >&2; exit 1; }
    cat > /tmp/icp.toml <<TOML
[wso2.icp.runtime.bridge]
serverUrl = "${ICP_SERVER_URL:-https://icp:9445}"
secret = "$(cat "$ICP_SECRET_FILE")"
project = "${ICP_PROJECT:?ICP_PROJECT is required}"
integration = "${ICP_INTEGRATION:?ICP_INTEGRATION is required}"
environment = "${ICP_ENVIRONMENT:-dev}"
runtimeHostUrl = "${ICP_RUNTIME_HOST_URL:-http://localhost}"
TOML
    FILES="$FILES:/tmp/icp.toml"
    # The ICP console reaches the Workflow Management API with the same secret as an API key (its human-task pages);
    # add it to the API's settings in a copy of the mounted Config.toml.
    if grep -q '^\[ballerina.workflow.management.rest\]' /app/config/Config.toml; then
        sed "/^\[ballerina.workflow.management.rest\]/a enableApiKey = true\\
apiKeyValue = \"$(cat "$ICP_SECRET_FILE")\"" /app/config/Config.toml > /tmp/Config.toml
        FILES="/tmp/Config.toml:/tmp/icp.toml"
    fi
fi

# The model provider section, from config/ai-provider.toml (not in git), for samples with agents.
if [ -s /app/extra/ai-provider.toml ]; then
    FILES="$FILES:/app/extra/ai-provider.toml"
elif [ -d /app/extra ]; then
    echo "[entrypoint] no config/ai-provider.toml: the agent cannot reach its model" >&2
fi

export BAL_CONFIG_FILES="$FILES"
exec java -jar /app/app.jar
