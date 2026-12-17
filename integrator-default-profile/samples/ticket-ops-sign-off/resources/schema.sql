-- Tables used by the ticket agent.

CREATE TABLE IF NOT EXISTS tickets (
    id             BIGSERIAL PRIMARY KEY,
    correlation_id UUID UNIQUE NOT NULL DEFAULT gen_random_uuid(),
    status         TEXT NOT NULL,
    subject        TEXT NOT NULL,
    chat_id        TEXT NOT NULL,          -- requester's Telegram chat ID
    updated_at     TIMESTAMP DEFAULT NOW()
);

-- One row per tool call the agent paused on. Buttons refer to it by id; it can be decided once.
CREATE TABLE IF NOT EXISTS approval_requests (
    id                 BIGSERIAL PRIMARY KEY,
    approval_id        TEXT UNIQUE NOT NULL,   -- ai:ApprovalRequest.id
    session_id         TEXT NOT NULL,          -- agent session, "telegram:<chat id>"
    requester_chat_id  TEXT NOT NULL,
    tool_name          TEXT NOT NULL,
    arguments          JSONB NOT NULL,         -- arguments the agent proposed
    state              TEXT NOT NULL DEFAULT 'pending',  -- pending | approved | rejected | expired | failed
    manager_message_id BIGINT,
    expires_at         TIMESTAMPTZ NOT NULL,
    decided_by         TEXT,                   -- Telegram user ID of the manager, or 'system'
    decided_at         TIMESTAMPTZ,
    created_at         TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS ticket_audit (
    id             BIGSERIAL PRIMARY KEY,
    ticket_id      BIGINT REFERENCES tickets(id),
    request_id     BIGINT REFERENCES approval_requests(id),
    correlation_id UUID,
    action         TEXT NOT NULL,          -- requested | approve | reject | expired | invalid | update
    new_status     TEXT,
    actor_chat_id  TEXT,                   -- Telegram ID of the requester or manager, or 'system'
    detail         TEXT,                   -- proposed arguments, reason, or refusal reason
    created_at     TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS workflow_errors (
    id             BIGSERIAL PRIMARY KEY,
    workflow_id    TEXT,
    workflow_name  TEXT,
    execution_id   TEXT,
    error_message  TEXT,
    json_payload   JSONB,
    created_at     TIMESTAMP DEFAULT NOW()
);

-- Agent memory (ballerinax/ai.memory.postgresql): conversation history and paused-run checkpoints.
CREATE TABLE IF NOT EXISTS chat_messages (
    id           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    message_key  TEXT NOT NULL,
    message_role TEXT NOT NULL CHECK (message_role IN ('user', 'system', 'assistant', 'function')),
    message_json TEXT NOT NULL,
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS chat_messages_key_id_idx ON chat_messages (message_key, id);
CREATE UNIQUE INDEX IF NOT EXISTS chat_messages_system_uidx ON chat_messages (message_key) WHERE message_role = 'system';

CREATE TABLE IF NOT EXISTS checkpoints (
    session_id    TEXT PRIMARY KEY,
    approval_json TEXT NOT NULL,
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Sample ticket. Replace the chat_id with the requester's Telegram chat ID
-- (send /help to the bot to see it).
INSERT INTO tickets (correlation_id, status, subject, chat_id)
VALUES ('6f1c2b8e-3d4a-4f5b-9c6d-7e8f9a0b1c2d', 'open', 'VPN access for new laptop', '<requester-chat-id>')
ON CONFLICT (correlation_id) DO NOTHING;
