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

-- Sign-in to ICP with Thunder: each identity provider group becomes an ICP group holding the role of the same name.
USE icp_db;

INSERT IGNORE INTO user_groups (group_id, group_name, org_uuid, description) VALUES
    ('d2000000-0000-4000-8000-000000000001', 'Store Managers', 1, 'Identity provider group StoreManager'),
    ('d2000000-0000-4000-8000-000000000002', 'Buyers', 1, 'Identity provider group Buyer'),
    ('d2000000-0000-4000-8000-000000000003', 'Area Managers', 1, 'Identity provider group AreaManager');

INSERT IGNORE INTO group_role_mapping (group_id, role_id, org_uuid) VALUES
    ('d2000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000001', 1),
    ('d2000000-0000-4000-8000-000000000002', 'd1000000-0000-4000-8000-000000000002', 1),
    ('d2000000-0000-4000-8000-000000000003', 'd1000000-0000-4000-8000-000000000003', 1);

INSERT IGNORE INTO sso_group_mappings (mapping_id, org_uuid, issuer, claim_name, claim_value, group_id) VALUES
    ('d3000000-0000-4000-8000-000000000001', 1, 'https://localhost:8095', 'groups', 'StoreManager',
     'd2000000-0000-4000-8000-000000000001'),
    ('d3000000-0000-4000-8000-000000000002', 1, 'https://localhost:8095', 'groups', 'Buyer',
     'd2000000-0000-4000-8000-000000000002'),
    ('d3000000-0000-4000-8000-000000000003', 1, 'https://localhost:8095', 'groups', 'AreaManager',
     'd2000000-0000-4000-8000-000000000003');
