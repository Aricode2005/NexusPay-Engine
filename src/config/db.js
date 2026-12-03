import pg from 'pg';
import dotenv from 'dotenv';

dotenv.config();

const { Pool } = pg;

const pool = new Pool({
    host: process.env.DB_HOST,
    port: process.env.DB_PORT,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME,
    // Per API process: (processes x max) must stay below PostgreSQL's max_connections.
    max: Number(process.env.DB_POOL_MAX) || 20,
    // Fail fast instead of queueing forever when the pool is exhausted.
    connectionTimeoutMillis: Number(process.env.DB_CONNECT_TIMEOUT_MS) || 5000,
    idleTimeoutMillis: Number(process.env.DB_IDLE_TIMEOUT_MS) || 30000,
});

pool.connect((err, client, release) => {
    if (err) {
        console.error('Error acquiring client from database pool:', err.stack);
    } else {
        console.log('Successfully connected to PostgreSQL database!');
    }
    if (client) release();
});

export default pool;