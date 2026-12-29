BEGIN;

CREATE SCHEMA IF NOT EXISTS data_intelligence_n8n;

CREATE TABLE IF NOT EXISTS data_intelligence_n8n.feed_reference (
    job_id bigint PRIMARY KEY CHECK (job_id > 0),
    company_id bigint NOT NULL CHECK (company_id > 0),
    job jsonb NOT NULL CHECK (jsonb_typeof(job) = 'object'),
    observed_at timestamptz NOT NULL DEFAULT statement_timestamp()
);

CREATE TABLE IF NOT EXISTS data_intelligence_n8n.change_events (
    event_id bigint PRIMARY KEY CHECK (event_id > 0),
    job_id bigint NOT NULL CHECK (job_id > 0),
    company_id bigint NOT NULL CHECK (company_id > 0),
    event_type text NOT NULL CHECK (event_type <> ''),
    occurred_at timestamptz NOT NULL,
    event jsonb NOT NULL CHECK (jsonb_typeof(event) = 'object')
);

CREATE TABLE IF NOT EXISTS data_intelligence_n8n.change_checkpoint (
    stream text PRIMARY KEY,
    cursor text CHECK (cursor IS NULL OR length(cursor) BETWEEN 1 AND 1024),
    revision bigint NOT NULL DEFAULT 0,
    saved_at timestamptz NOT NULL DEFAULT statement_timestamp()
);

-- Use a single SQL statement for the entire batch and checkpoint. The caller
-- supplies the revision read before requesting the Actor run.
CREATE OR REPLACE FUNCTION data_intelligence_n8n.apply_change_batch(
    stream_name text, expected_revision bigint, resume_cursor text, events jsonb
) RETURNS TABLE (inserted integer, checkpoint_revision bigint)
LANGUAGE plpgsql
SET search_path = pg_catalog
AS $$
DECLARE
    current_revision bigint;
BEGIN
    IF resume_cursor IS NULL OR length(resume_cursor) NOT BETWEEN 1 AND 1024
        OR events IS NULL OR jsonb_typeof(events) <> 'array'
    THEN
        RAISE EXCEPTION 'Invalid Changes batch';
    END IF;
    IF jsonb_array_length(events) > 200 THEN
        RAISE EXCEPTION 'Changes batch exceeds 200 events';
    END IF;

    INSERT INTO data_intelligence_n8n.change_checkpoint (stream)
    VALUES (stream_name)
    ON CONFLICT (stream) DO NOTHING;

    SELECT c.revision INTO STRICT current_revision
    FROM data_intelligence_n8n.change_checkpoint AS c
    WHERE c.stream = stream_name
    FOR UPDATE;

    IF current_revision <> expected_revision THEN
        RAISE EXCEPTION 'Checkpoint changed. Rerun from the saved cursor.';
    END IF;

    INSERT INTO data_intelligence_n8n.change_events
        (event_id, job_id, company_id, event_type, occurred_at, event)
    SELECT (e->>'id')::bigint, (e->>'job_id')::bigint, (e->>'company_id')::bigint,
        e->>'event', (e->>'occurred_at')::timestamptz, e
    FROM jsonb_array_elements(events) AS entries(e)
    ON CONFLICT (event_id) DO NOTHING;
    GET DIAGNOSTICS inserted = ROW_COUNT;

    UPDATE data_intelligence_n8n.change_checkpoint AS c
    SET cursor = resume_cursor, revision = revision + 1, saved_at = statement_timestamp()
    WHERE c.stream = stream_name
    RETURNING c.revision INTO checkpoint_revision;

    RETURN NEXT;
END;
$$;

COMMIT;
