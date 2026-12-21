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

-- Single sign-on to the ICP console with Thunder: Thunder's AccountingOfficer group -> the console group Accounting Officers -> the role
-- AccountingOfficer (05-officer-role.sql). The issuer must string-equal the token's `iss`, Thunder's browser-facing address.
USE icp_db;

INSERT IGNORE INTO user_groups (group_id, group_name, org_uuid, description) VALUES
    ('d2000000-0000-4000-8000-000000000001', 'Accounting Officers', 1, 'Identity provider group AccountingOfficer');

INSERT IGNORE INTO group_role_mapping (group_id, role_id, org_uuid) VALUES
    ('d2000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000001', 1);

INSERT IGNORE INTO sso_group_mappings (mapping_id, org_uuid, issuer, claim_name, claim_value, group_id) VALUES
    ('d3000000-0000-4000-8000-000000000001', 1, 'https://localhost:8095', 'groups', 'AccountingOfficer',
     'd2000000-0000-4000-8000-000000000001');
