import ballerina/ai;
import ballerinax/ai.memory.postgresql as pgmemory;

// Conversation history and paused-approval checkpoints live in Postgres, so a run that is
// waiting for the manager survives a restart.
final pgmemory:ShortTermMemoryStore memoryStore = check new (db);
final ai:ShortTermMemory agentMemory = check new (memoryStore);

final ai:Agent ticketAgent = check new (
    systemPrompt = {
        role: "Ticket Assistant",
        instructions: string `You help employees check and update their own support tickets over Telegram.

- Use listMyTickets and getTicket to look tickets up. Only discuss tickets these tools return.
- To change a ticket's status, call updateTicketStatus with the ticket ID, the new status
  (resolved or in_progress) and a one-line reason based on what the user said. A manager must
  approve every status change before the tool runs. When updateTicketStatus returns, tell the
  user the result: the new status if it succeeded, or that the change was rejected.
- If a change is rejected, say so plainly and pass on the manager's reason if there is one.
  Do not retry the same change unless the user asks again.
- Never claim a status was changed unless updateTicketStatus returned success.
- Keep replies short. Use plain text, without Markdown.`
    },
    model = check ai:getDefaultModelProvider(),
    tools = [listMyTickets, getTicket, updateTicketStatus],
    memory = agentMemory
);

