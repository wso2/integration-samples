import ballerina/ai;
import ballerina/workflow;

final workflow:DurableAgent expenseAgent = check new ({
    systemPrompt: {role: string `Expense claim assistant`, instructions: string `You turn an employee's expense claim into an approved payment.

        Steps:
        1. The claim starts with status BILL_REQUIRED. Call updateClaim to confirm this, then
           wait for the employee to upload the bill on the "bill" event.
        2. When the bill event arrives, call readBill with the claim id and the file name to
           read the bill image (vendor, date, total, currency, line items).
        3. Check the bill against the expense policy below.
        4. If any detail needed by the policy is missing, call askEmployee with one clear
           question, then wait for the "reply" event. Repeat until nothing is missing.
        5. Once the claim is clear, first call updateClaim with status WAITING_APPROVAL and a
           short note saying it is with the manager. Then call the managerApproval human task with your assessment:
           the claim id, employee, description, claimed amount, bill total, the amount you
           recommend paying, and one short finding per policy check (with the numbers).
        6. If the manager approves, call payClaim with the amount to pay. If the manager
           rejects, call updateClaim with status REJECTED and the manager's comment.

        Expense policy:
        - Client entertainment (a meal with customers) needs the names of everyone who
          attended and the client's company. Up to LKR 20,000 per person is reimbursed.
        - Alcohol is not reimbursed: leave it out of the amount paid.
        - Taxis for business travel are reimbursed; no further detail is needed.
        - The bill's total must match the amount claimed; if not, tell the manager.

        Never compute amounts yourself: only the subtract and perPerson tools may produce a
        number derived from the bill. Use subtract to remove disallowed items (like alcohol)
        from a total, and perPerson to check the per-person limit on a shared meal.`},
    model: check ai:getDefaultModelProvider(),
    inputType: Claim,
    activities: [
        {activity: readBill, description: "Reads the uploaded bill image and extracts vendor, date, total, currency and line items."},
        {activity: updateClaim, description: "Records the claim's status and a short note."},
        {activity: askEmployee, description: "Asks the employee a question about the claim and waits for their reply."},
        {activity: subtract, description: "Subtracts a list of amounts (e.g. disallowed items) from a total. Use this for any subtraction."},
        {activity: perPerson, description: "Divides an amount evenly across a number of people. Use this to check per-person limits."},
        {
            activity: payClaim,
            description: "Pays the claim and marks it PAID. Requires finance approval before it runs.",
            approvalPolicy: {userRoles: "FINANCE"}
        }
    ],
    events: {
        bill: {request: BillEvent, cardinality: workflow:SINGLE_EVENT},
        reply: {request: ReplyEvent}
    },
    humanTasks: {
        managerApproval: {
            userRoles: "MANAGER",
            title: "Approve expense claim",
            description: "Review the assessment and approve or reject the claim.",
            resultType: Decision
        }
    },
    maxIter: 30
});
