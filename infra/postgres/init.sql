CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE TABLE tenants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    api_key VARCHAR(64) UNIQUE NOT NULL,
    error_threshold_per_min INTEGER DEFAULT 60,
    slack_webhook_url TEXT,
    retention_days INTEGER DEFAULT 7,
    last_alerted_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE logs (
    id BIGSERIAL PRIMARY KEY,
    tenant_id UUID REFERENCES tenants(id) ON DELETE CASCADE,
    service_name VARCHAR(50),
    level VARCHAR(10) NOT  NULL,
    message TEXT NOT NULL,
    meta JSONB,
    timestamp TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_logs_tenant_service_time ON logs(tenant_id,service_name,timestamp DESC);

CREATE TABLE alerts (
    id SERIAL PRIMARY KEY,
    tenant_id UUID REFERENCES tenant(id) ON DELETE CASCADE,
    severity VARCHAR(20) NOT NULL,
    reason TEXT NOT NULL,
    triggered_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
/*
NEEDS AN ADDITIONAL ALERT RULES 
TABLE AND A FEW MORE ADJUSTMENTS
*/