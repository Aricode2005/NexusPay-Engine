-- Required before deploying the frontend that sends idempotencyKey.
-- CONCURRENTLY cannot run inside a transaction, so do not wrap this in BEGIN/COMMIT:
--   psql -U postgres -d wallet_db -f database/migrations/002_idempotency_key.sql
ALTER TABLE public.transactions ADD COLUMN IF NOT EXISTS idempotency_key varchar(255);
CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS transactions_idempotency_key_key
    ON public.transactions (idempotency_key)
    WHERE idempotency_key IS NOT NULL;
