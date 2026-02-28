This is the "blueprint" 
I am building a **Distributed Event-Driven Pipeline**.

---

## ArcanePulse: The Detailed Architecture

### 1. The Ingestion Tier (The Gateway)

* **Service:** `ingestion-service` (Node.js)
* **Role:** The only service exposed to the internet.
* **Logic:** * Receives `POST /logs`.
* Validates the `API-Key` against a **Redis Cache** (which syncs with Postgres).
* Checks the JSON structure.
* **Action:** Immediately pushes the log to **Kafka Topic: `raw-logs**` and returns `202 Accepted`.


* **System Benefit:** Since it doesn't wait for a DB write, it can handle thousands of concurrent connections.

### 2. The Streaming Tier (The Brain)

* **Service:** `analysis-service` (Node.js)
* **Role:** Real-time stream processing.
* **Logic:**
* Consumes from **Kafka Topic: `raw-logs**`.
* Uses **Redis** to implement a **Sliding Window**. It increments a counter: `tenant:{id}:errors:{timestamp_minute}`.
* Checks if the new count > the `threshold` stored in its memory.


* **Action:** If a threshold is crossed, it pushes an "Alert Task" to **RabbitMQ Exchange: `alerts-fanout**`.

### 3. The Task Tier (The Alerter)

* **Service:** `alert-worker` (Node.js)
* **Role:** Reliable notification delivery.
* **Logic:**
* Consumes from **RabbitMQ**.
* Sends a webhook to Slack/Email.
* **Fault Tolerance:** If the webhook fails (e.g., Slack is down), it uses **RabbitMQ Dead Letter Queues (DLQ)** to retry with exponential backoff (1m, 5m, 15m).



### 4. The Storage Tier (Hot & Cold)

* **Service:** `archiver-service` (Node.js)
* **Role:** Data persistence and lifecycle.
* **The Warm Path (Postgres):** Every 1,000 logs, it performs a `BULK INSERT` into Postgres. This allows users to search their recent history (e.g., "Show me all errors from the last hour").
* **The Cold Path (MinIO):** Every 10,000 logs, it bundles them into a `.parquet` or `.json.gz` file and uploads it to MinIO.
* **Retention:** A background job deletes logs from Postgres after 7 days, but the MinIO files stay forever.

---

## The Data Flow Diagram

1. **Event In:** `Log { ERROR, Tenant_A }`
2. **Buffer:** Kafka (Prevents system crash)
3. **Real-time:** Redis (Updates counter instantly)
4. **Reliability:** RabbitMQ (Ensures alert gets sent)
5. **Search:** Postgres (Stores for human viewing)
6. **Archive:** MinIO (Stores for long-term audit)


