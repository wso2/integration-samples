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

# Starts the demo over: terminates the running season, planner and assistant runs, and clears the store page. Closed runs
# stay in ICP.
set -euo pipefail
cd "$(dirname "$0")/.."
docker compose exec -T temporal temporal workflow terminate --address temporal:7233 --yes \
    --query "ExecutionStatus='Running'" --reason "demo reset" >/dev/null 2>&1 || true
curl -s -X POST localhost:8090/api/reset >/dev/null && echo "demo reset"
