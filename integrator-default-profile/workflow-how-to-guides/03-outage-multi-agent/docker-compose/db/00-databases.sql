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

-- One MySQL server for the demo: the Integration Control Plane and (created by Temporal's own setup) the workflow
-- history.
CREATE DATABASE IF NOT EXISTS icp_db;
CREATE DATABASE IF NOT EXISTS credentials_db;

CREATE USER IF NOT EXISTS 'icp'@'%' IDENTIFIED BY 'icp';
GRANT ALL PRIVILEGES ON icp_db.* TO 'icp'@'%';
GRANT ALL PRIVILEGES ON credentials_db.* TO 'icp'@'%';
FLUSH PRIVILEGES;
