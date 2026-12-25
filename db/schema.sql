CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE TYPE run_status AS ENUM ('RUNNING', 'WAITING_HITL', 'COMPLETED', 'FAILED');
CREATE TYPE approval_status AS ENUM ('PENDING_APPROVAL', 'EXECUTED', 'REJECTED');
CREATE TYPE tool_status AS ENUM ('SUCCESS', 'TIMEOUT', 'ERROR', 'FALLBACK_USED');

CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    full_name VARCHAR(150) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'DEMO_USER',
    password_hash TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE business_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID REFERENCES users(id) ON DELETE SET NULL,
    record_type VARCHAR(100) NOT NULL,
    title VARCHAR(255) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'ACTIVE',
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    is_synthetic BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE agent_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    user_prompt TEXT NOT NULL,
    status run_status NOT NULL DEFAULT 'RUNNING',
    final_response TEXT,
    started_at TIMESTAMPTZ DEFAULT NOW(),
    finished_at TIMESTAMPTZ
);

CREATE TABLE agent_tool_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    run_id UUID NOT NULL REFERENCES agent_runs(id) ON DELETE CASCADE,
    tool_name VARCHAR(100) NOT NULL,
    is_critical BOOLEAN NOT NULL DEFAULT FALSE,
    input_payload JSONB NOT NULL DEFAULT '{}'::jsonb,
    output_payload JSONB,
    status tool_status NOT NULL DEFAULT 'SUCCESS',
    error_message TEXT,
    latency_ms INTEGER,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE approval_gates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    run_id UUID NOT NULL REFERENCES agent_runs(id) ON DELETE CASCADE,
    tool_log_id UUID REFERENCES agent_tool_logs(id) ON DELETE SET NULL,
    action_type VARCHAR(100) NOT NULL,
    proposed_payload JSONB NOT NULL,
    ai_reasoning TEXT NOT NULL,
    status approval_status NOT NULL DEFAULT 'PENDING_APPROVAL',
    reviewed_by UUID REFERENCES users(id) ON DELETE SET NULL,
    reviewer_note TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    decided_at TIMESTAMPTZ
);

CREATE INDEX idx_business_records_type ON business_records(record_type);
CREATE INDEX idx_agent_runs_user ON agent_runs(user_id);
CREATE INDEX idx_tool_logs_run ON agent_tool_logs(run_id);
CREATE INDEX idx_approval_gates_status ON approval_gates(status);