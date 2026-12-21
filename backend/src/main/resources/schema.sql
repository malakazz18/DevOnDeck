-- Hibernate creates new databases. Existing PostgreSQL databases still require
-- job_id, so allow either kind of listing before Hibernate updates the mappings.
ALTER TABLE IF EXISTS applications
    ALTER COLUMN job_id DROP NOT NULL,
    ADD COLUMN IF NOT EXISTS offer_id bigint
        CONSTRAINT applications_one_listing CHECK ((job_id IS NULL) <> (offer_id IS NULL));
