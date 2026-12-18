-- Copyright (c) 2026, Choreo Labs LLC. (https://choreolabs.com).
--
-- Choreo Labs licenses this file to you under the Apache License,
-- Version 2.0 (the "License"); you may not use this file except
-- in compliance with the License.
-- You may obtain a copy of the License at
--
--   http://www.apache.org/licenses/LICENSE-2.0
--
-- Unless required by applicable law or agreed to in writing,
-- software distributed under the License is distributed on an
-- "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
-- KIND, either express or implied.  See the License for the
-- specific language governing permissions and limitations
-- under the License.

-- The accounting officer: the award approval is addressed to the role AccountingOfficer, and the console forwards its
-- role names to the Workflow Management API. For the demo the role goes to the Super Admins group (admin / admin).
USE icp_db;

INSERT IGNORE INTO roles_v2 (role_id, role_name, org_id, description) VALUES
    ('d1000000-0000-4000-8000-000000000001', 'AccountingOfficer', 1, 'Accounting officer: approves contract awards');

INSERT IGNORE INTO group_role_mapping (group_id, role_id, org_uuid)
SELECT group_id, 'd1000000-0000-4000-8000-000000000001', 1 FROM user_groups WHERE group_name = 'Super Admins';

INSERT IGNORE INTO role_permission_mapping (role_id, permission_id)
SELECT 'd1000000-0000-4000-8000-000000000001', permission_id FROM permissions
 WHERE permission_name IN ('workflow_mgt:view_workflows', 'workflow_mgt:manage_workflows',
                           'workflow_mgt:view_human_tasks', 'workflow_mgt:manage_human_tasks',
                           'project_mgt:view', 'integration_mgt:view', 'observability_mgt:view_logs');
