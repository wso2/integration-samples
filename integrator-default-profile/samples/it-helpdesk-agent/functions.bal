import ballerina/time;

const int maxFailedIdChecks = 3;
const decimal idLockoutSeconds = 900;

// In production, replace this store with Microsoft Entra ID (Microsoft Graph users API).
isolated map<Employee> directory = {
    "alice.johnson@acme.com": {
        email: "alice.johnson@acme.com",
        name: "Alice Johnson",
        employeeId: "E1001",
        department: "Engineering",
        managerEmail: "bob.smith@acme.com",
        status: "Active",
        apps: ["Slack", "Zoom", "Jira", "Confluence"]
    },
    "bob.smith@acme.com": {
        email: "bob.smith@acme.com",
        name: "Bob Smith",
        employeeId: "E1002",
        department: "Engineering",
        managerEmail: "grace.hall@acme.com",
        status: "Active",
        apps: ["Slack", "Zoom", "Jira", "Confluence", "AWS console"]
    },
    "carol.davis@acme.com": {
        email: "carol.davis@acme.com",
        name: "Carol Davis",
        employeeId: "E1003",
        department: "Sales",
        managerEmail: "grace.hall@acme.com",
        status: "Active",
        apps: ["Slack", "Zoom", "Salesforce"]
    },
    "david.lee@acme.com": {
        email: "david.lee@acme.com",
        name: "David Lee",
        employeeId: "E1004",
        department: "Finance",
        managerEmail: "emma.wilson@acme.com",
        status: "Locked",
        apps: ["Slack", "Payroll"]
    },
    "emma.wilson@acme.com": {
        email: "emma.wilson@acme.com",
        name: "Emma Wilson",
        employeeId: "E1005",
        department: "Finance",
        managerEmail: "grace.hall@acme.com",
        status: "Active",
        apps: ["Slack", "Zoom", "Confluence", "Payroll"]
    }
};

// In production, replace this store with ServiceNow requests or Microsoft Entra ID entitlement management.
isolated map<AccessRequest> accessRequests = {};

// In production, replace this store with ServiceNow incidents (Table API).
isolated map<Ticket> tickets = {
    "INC10001": {
        ticketId: "INC10001",
        employeeEmail: "alice.johnson@acme.com",
        category: "Hardware",
        priority: "Medium",
        summary: "Laptop battery drains within one hour. Tried power settings and a different charger.",
        status: "In Progress",
        createdAt: "2026-11-10T09:15:00Z",
        updatedAt: "2026-11-11T14:02:00Z"
    },
    "INC10002": {
        ticketId: "INC10002",
        employeeEmail: "carol.davis@acme.com",
        category: "Network",
        priority: "Medium",
        summary: "VPN disconnects every few minutes from home. Tried reconnecting and switching Wi-Fi networks.",
        status: "Open",
        createdAt: "2026-11-12T16:40:00Z",
        updatedAt: "2026-11-12T16:40:00Z"
    }
};

// In production, replace this store with a shared cache such as Redis, or the identity provider's own throttling.
isolated map<IdCheckFailures> failedIdChecks = {};

isolated function nowString() returns string {
    return time:utcToString(time:utcNow());
}

isolated function normalizeEmail(string email) returns string {
    return email.trim().toLowerAscii();
}

isolated function isSensitiveApp(App app) returns boolean {
    return app == "Salesforce" || app == "AWS console" || app == "Payroll";
}

isolated function toProfile(Employee employee) returns EmployeeProfile {
    return {
        email: employee.email,
        name: employee.name,
        department: employee.department,
        status: employee.status,
        apps: employee.apps.clone()
    };
}

isolated function toAccessRequestView(AccessRequest request) returns AccessRequestView {
    AccessRequestView view = {
        requestId: request.requestId,
        employeeEmail: request.employeeEmail,
        app: request.app,
        status: request.status,
        requestedAt: request.requestedAt
    };
    string? decidedAt = request.decidedAt;
    if decidedAt is string {
        view.decidedAt = decidedAt;
    }
    string? comment = request.comment;
    if comment is string {
        view.comment = comment;
    }
    return view;
}

isolated function findEmployee(string email) returns Employee? {
    string key = normalizeEmail(email);
    lock {
        Employee? employee = directory[key];
        if employee is Employee {
            return employee.clone();
        }
    }
    return ();
}

isolated function setEmployeeStatus(string email, AccountStatus status) {
    string key = normalizeEmail(email);
    lock {
        Employee? employee = directory[key];
        if employee is Employee {
            employee.status = status;
        }
    }
}

isolated function verifyEmployeeId(string email, string expectedId, string givenId) returns IdCheckResult {
    string key = normalizeEmail(email);
    time:Utc now = time:utcNow();
    lock {
        IdCheckFailures? failures = failedIdChecks[key];
        time:Utc[] recent = [];
        if failures is IdCheckFailures {
            time:Utc[] previous = failures.failedAt;
            int previousCount = previous.length();
            if previousCount >= maxFailedIdChecks {
                time:Utc lastFailure = previous[previousCount - 1];
                decimal elapsed = time:utcDiffSeconds(now, lastFailure);
                if elapsed < idLockoutSeconds {
                    return "LOCKED_OUT";
                }
            }
            foreach time:Utc failedAt in previous {
                decimal age = time:utcDiffSeconds(now, failedAt);
                if age < idLockoutSeconds {
                    recent.push(failedAt.clone());
                }
            }
        }
        if expectedId == givenId.trim().toUpperAscii() {
            _ = failedIdChecks.removeIfHasKey(key);
            return "MATCH";
        }
        recent.push(now);
        failedIdChecks[key] = {failedAt: recent};
        if recent.length() >= maxFailedIdChecks {
            return "LOCKED_OUT";
        }
        return "MISMATCH";
    }
}

isolated function grantAppAccess(string email, App app) {
    string key = normalizeEmail(email);
    lock {
        Employee? employee = directory[key];
        if employee is Employee {
            int? existing = employee.apps.indexOf(app);
            if existing is () {
                employee.apps.push(app);
            }
        }
    }
}

isolated function createAccessRequest(string email, App app, string managerEmail) returns AccessRequest {
    string key = normalizeEmail(email);
    lock {
        foreach AccessRequest existing in accessRequests {
            if existing.employeeEmail == key && existing.app == app && existing.status == "PENDING" {
                return existing.clone();
            }
        }
        string requestId = string `AR-${1001 + accessRequests.length()}`;
        AccessRequest request = {
            requestId,
            employeeEmail: key,
            app,
            managerEmail,
            status: "PENDING",
            requestedAt: nowString()
        };
        accessRequests[requestId] = request;
        return request.clone();
    }
}

isolated function findAccessRequest(string requestId) returns AccessRequest? {
    string key = requestId.trim().toUpperAscii();
    lock {
        AccessRequest? request = accessRequests[key];
        if request is AccessRequest {
            return request.clone();
        }
    }
    return ();
}

isolated function pendingAccessRequestsFor(string managerEmail) returns AccessRequest[] {
    string key = normalizeEmail(managerEmail);
    lock {
        AccessRequest[] pending = from AccessRequest request in accessRequests
            where normalizeEmail(request.managerEmail) == key && request.status == "PENDING"
            select request.clone();
        return pending.clone();
    }
}

isolated function decideAccessRequest(string requestId, string managerEmail, boolean approve, string? comment)
        returns AccessRequest|NotFoundError|ForbiddenError|ConflictError {
    string key = requestId.trim().toUpperAscii();
    AccessRequest decided;
    lock {
        AccessRequest? request = accessRequests[key];
        if request is () {
            return error NotFoundError(string `Access request ${key} was not found.`);
        }
        if normalizeEmail(managerEmail) != normalizeEmail(request.managerEmail) {
            return error ForbiddenError(string `Only the employee's manager can decide access request ${key}.`);
        }
        if request.status != "PENDING" {
            return error ConflictError(string `Access request ${key} was already ${request.status}.`);
        }
        request.status = approve ? "APPROVED" : "REJECTED";
        request.decidedAt = nowString();
        if comment is string {
            request.comment = comment;
        }
        decided = request.clone();
    }
    if approve {
        grantAppAccess(decided.employeeEmail, decided.app);
    }
    return decided;
}

isolated function createTicket(string email, TicketCategory category, TicketPriority priority, string summary)
        returns Ticket {
    string key = normalizeEmail(email);
    string timestamp = nowString();
    lock {
        string ticketId = string `INC${10001 + tickets.length()}`;
        Ticket ticket = {
            ticketId,
            employeeEmail: key,
            category,
            priority,
            summary,
            status: "Open",
            createdAt: timestamp,
            updatedAt: timestamp
        };
        tickets[ticketId] = ticket;
        return ticket.clone();
    }
}

isolated function findTicket(string ticketId) returns Ticket? {
    string key = ticketId.trim().toUpperAscii();
    lock {
        Ticket? ticket = tickets[key];
        if ticket is Ticket {
            return ticket.clone();
        }
    }
    return ();
}

isolated function findTicketsByEmployee(string email) returns Ticket[] {
    string key = normalizeEmail(email);
    lock {
        Ticket[] found = from Ticket ticket in tickets
            where ticket.employeeEmail == key
            select ticket;
        return found.clone();
    }
}
