# 🚀 NexusPay Engine Backend

A high-performance, event-driven backend for a FinTech wallet application. This API handles secure money transfers using a two-step Intent/Execute architecture, pessimistic database locking to prevent double-spending, and Apache Kafka for asynchronous event notifications.

## 🤖 AI Features

We've recently integrated advanced Agentic AI and RAG architectures to provide intelligent financial features directly within the backend.

### 1. Autonomous Fraud Detection Agent (LangGraph)
We replaced traditional, brittle `if/else` fraud scripts with a fully autonomous **ReAct AI Agent** powered by `createReactAgent` (LangGraph) and Qwen 2.5 7B.

*   **Perception & Memory:** The agent dynamically queries PostgreSQL for real-time velocity (10 mins, 1 hour) and historical user baselines (30 days).
*   **Reasoning:** The LLM evaluates the full context to identify complex fraud patterns that hardcoded rules would miss.
*   **Action (LangChain Tools):** The agent can autonomously execute tools to freeze accounts (`freeze_account`), send alerts (`send_fraud_alert`), or flag for compliance review (`flag_for_review`).
*   **Asynchronous:** It runs entirely inside a Kafka consumer worker so it never blocks the main payment API.

### 2. AI Financial Assistant (RAG Pipeline)
A highly optimized Retrieval-Augmented Generation (RAG) pipeline allowing users to chat with their transaction history.

*   **Cost & Latency Optimized:** Uses Semantic Routing to intercept casual chat ("Hi") and bypass the database/embeddings entirely.
*   **100% Data Isolation:** Unlike massive global vector databases (Pinecone), this creates an ephemeral, per-user `MemoryVectorStore`. It guarantees the LLM can only retrieve records matching the user's UUID.
*   **5-Minute TTL Cache:** Follow-up questions skip the PostgreSQL/Embedding phase and instantly search the cached Vector Store in RAM.

#### RAG Interface Screenshots

![AI Chat Interface - Greeting & Recent Txns](docs/assets/rag_chat_1.png)
*The AI greeting the user and summarizing recent transaction history.*

![AI Chat Interface - Detailed Query](docs/assets/rag_chat_2.png)
*Retrieving a detailed breakdown of the last 5 transactions using the Vector Store.*

![AI Chat Interface - Date Specific Query](docs/assets/rag_chat_3.png)
*The LLM successfully reasoning over the provided context to answer date-specific questions.*

---

## ⚙️ System Architecture & Features
* **Two-Step Payment Flow:** Modeled after UPI/Stripe, separating transaction intent from execution.
* **Idempotency & Concurrency Control:** Implemented PostgreSQL pessimistic locking (`FOR UPDATE`) and mathematical lock-ordering to prevent deadlocks and race conditions during high-frequency network retries.
* **Event-Driven Microservices:** Integrated **Apache Kafka** to decouple core synchronous banking logic from asynchronous side-effects (like email notifications).
* **Distributed Rate Limiting:** Utilized **Redis** to prevent brute-force login attacks and API abuse.
* **Automated Reconciliation:** Built a Node-Cron sweeper job to automatically expire abandoned transaction intents and keep the database state clean.

---

## 🧪 Concurrency & Load Testing (New!)

This engine is rigorously tested to handle high-concurrency financial transactions safely. 

### 1. Concurrency Safety (Jest)
To prove the system is immune to race conditions, I wrote an integration test suite using Jest and `Promise.all()` to bombard the server with simultaneous requests against a live PostgreSQL database.
*   **Double-Spend Prevention:** Fired 50 concurrent ₹10 transfers against a single account with a ₹100 balance. The system utilized `SELECT ... FOR UPDATE` row-level locks to ensure exactly 10 transfers succeeded, the remaining 40 were rejected, and the balance never dropped below ₹0.
*   **Deadlock Prevention:** Fired 200 simultaneous bidirectional transfers (A→B and B→A). Using deterministic lock ordering (`[senderId, receiverId].sort()`), the engine processed all 200 requests in under 2 seconds with zero deadlocks. Total network money was perfectly conserved.
*   **Idempotency:** Fired 20 identical transfer requests at the exact same millisecond. The system deduplicated them using application-level checks and DB unique constraints, processing exactly 1 transfer.

### 2. Performance & Latency Benchmarks (k6)
I benchmarked the API using **k6** to simulate 100 Virtual Users (VUs) continuously executing transfers.
*   By decoupling the notification system and offloading it to **Kafka** (event-driven architecture), the `p(95)` API latency dropped from **962ms** to **480ms** (a 50% improvement under heavy load).

---

## 💻 Tech Stack
* **Backend:** Node.js, Express.js
* **AI & LLMs:** LangChain, LangGraph, HuggingFace Inference, Qwen 2.5 7B
* **Database:** PostgreSQL
* **Message Broker:** Apache Kafka / KafkaJS
* **Caching & Rate Limiting:** Redis
* **Security:** JWT Authentication, bcrypt, Helmet.js
* **Testing:** Jest, k6

---
## 📊 Database Schema (ER Diagram)

The NexusPay Engine utilizes a highly normalized PostgreSQL relational database. The schema is designed to ensure ACID compliance, prevent double-spending via row-level locking, and maintain immutable transaction histories.

```mermaid
erDiagram
    %% Relationships
    USERS ||--o{ BANK_ACCOUNTS : "owns"
    USERS ||--o{ NOTIFICATIONS : "receives"
    USERS ||--o{ TRANSACTIONS : "sends (sender_id)"
    USERS ||--o{ TRANSACTIONS : "receives (receiver_id)"
    BANKS ||--o{ BANK_ACCOUNTS : "hosts"

    %% Tables and Columns
    USERS {
        uuid id PK
        varchar full_name
        varchar email UK
        varchar phone UK
        varchar aadhar_number UK
        varchar password_hash
        varchar mpin
        timestamp created_at
    }

    BANKS {
        uuid id PK
        varchar bank_name UK
        boolean is_active
    }

    BANK_ACCOUNTS {
        uuid id PK
        uuid user_id FK
        uuid bank_id FK
        varchar bank_name FK
        varchar user_handle UK
        varchar account_number
        varchar ifsc_code
        varchar branch
        numeric balance
        boolean is_primary
        timestamp created_at
    }

    NOTIFICATIONS {
        serial id PK
        uuid user_id FK
        varchar type
        varchar title
        text message
        boolean is_read
        timestamp created_at
    }

    TRANSACTIONS {
        uuid id PK
        uuid sender_id FK
        uuid receiver_id FK
        varchar order_id UK
        varchar sender_handle
        varchar sender_bank_name
        varchar sender_account_no
        varchar receiver_handle
        varchar receiver_bank_name
        varchar receiver_account_no
        numeric amount
        varchar status
        timestamp timestamp
        varchar idempotency_key UK
    }
```

---

## 🛠️ Local Setup & Installation

To run NexusPay Engine locally, you will need Node.js, PostgreSQL, Redis, and Apache Kafka installed on your machine (or running via Docker).

### 1. Clone the Repository
```bash
git clone https://github.com/YOUR_USERNAME/nexuspay-engine.git
cd nexuspay-engine
npm install
```

### 2. Scaling Configuration
| Variable | Default | Purpose |
|---|---|---|
| `DB_POOL_MAX` | `20` | Connections per API process. Keep processes × this below PostgreSQL's `max_connections`. |
| `DB_CONNECT_TIMEOUT_MS` | `5000` | How long a request waits for a free connection before failing. |
| `DB_IDLE_TIMEOUT_MS` | `30000` | When an idle connection is closed. |
| `REDIS_URL` | `redis://localhost:6379` | Shared Redis for rate limits. |
| `TRUST_PROXY_HOPS` | `0` | Number of trusted proxies in front of the API. Set to `1` behind one load balancer. |

The frontend reads its API address from `VITE_API_URL` at build time.

For an existing database, run the files in `database/migrations/` in order. Start the Kafka consumer separately with `npm run worker`.
