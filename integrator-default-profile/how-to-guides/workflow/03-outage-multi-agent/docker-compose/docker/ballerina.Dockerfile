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

# Builds the integration project (the build context) with the Ballerina 2201.14.1 toolchain and runs it on Java 25.
FROM ballerina/ballerina:2201.14.1 AS build
USER root
COPY . /src
WORKDIR /src
RUN rm -rf target && bal build && cp target/bin/*.jar /app.jar

FROM eclipse-temurin:25-jre
COPY --from=build /app.jar /app/app.jar
COPY --from=scripts entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh
WORKDIR /app
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
