-- Adds the indexes to an existing database without blocking writes.
-- CONCURRENTLY cannot run inside a transaction, so do not wrap this in BEGIN/COMMIT:
--   psql -U postgres -d wallet_db -f database/migrations/001_scaling_indexes.sql
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transactions_sender_time
    ON public.transactions (sender_id, "timestamp" DESC, id DESC);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transactions_receiver_time
    ON public.transactions (receiver_id, "timestamp" DESC, id DESC);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_notifications_user_time
    ON public.notifications (user_id, created_at DESC);
