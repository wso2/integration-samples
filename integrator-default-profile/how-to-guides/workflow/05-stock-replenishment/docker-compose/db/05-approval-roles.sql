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

-- The approval roles in ICP: StoreManager, Buyer and AreaManager. Each may view runs and complete human tasks. Super
-- Admins hold them too, so admin / admin sees every task.
USE icp_db;

INSERT IGNORE INTO roles_v2 (role_id, role_name, org_id, description) VALUES
    ('d1000000-0000-4000-8000-000000000001', 'StoreManager', 1, 'Store manager: approves the store''s stock plans'),
    ('d1000000-0000-4000-8000-000000000002', 'Buyer', 1, 'Category buyer: approves orders above the buyer limit'),
    ('d1000000-0000-4000-8000-000000000003', 'AreaManager', 1, 'Area manager: decides escalated approvals');

INSERT IGNORE INTO group_role_mapping (group_id, role_id, org_uuid)
SELECT g.group_id, r.role_id, 1 FROM user_groups g
  JOIN roles_v2 r ON r.role_id LIKE 'd1000000-0000-4000-8000-00000000000%'
 WHERE g.group_name = 'Super Admins';

INSERT IGNORE INTO role_permission_mapping (role_id, permission_id)
SELECT r.role_id, p.permission_id FROM roles_v2 r JOIN permissions p
 WHERE r.role_id LIKE 'd1000000-0000-4000-8000-00000000000%'
   AND p.permission_name IN ('workflow_mgt:view_workflows', 'workflow_mgt:manage_workflows',
                             'workflow_mgt:view_human_tasks', 'workflow_mgt:manage_human_tasks',
                             'project_mgt:view', 'integration_mgt:view', 'observability_mgt:view_logs');
