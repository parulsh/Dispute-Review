# Dispute Review Queue (Rails)

This is a small, but realistic, implementation of a Dispute Review Queue platform built with Ruby on Rails 8.1, PostgreSQL, Redis, and Sidekiq. It demonstrates core features like webhook ingestion, background job processing, a simple admin UI with Role-Based Access Control (RBAC), evidence handling, and two reporting pages.

## Project Goal & Design Principles

The goal was to build a focused slice of a financial platform, prioritizing clarity, consistent patterns, and explaining design decisions over feature-completeness.

**Key Architectural Decisions:**

*   **Thin Controllers / Fat Models & Services**: Controllers are kept minimal, delegating complex logic to ActiveRecord models (like the Dispute state machine) and dedicated service objects (for reports).
*   **Idempotent Webhook Processing**: Ensures duplicate or out-of-order webhook deliveries are handled gracefully without data corruption.
*   **Time Zone & Money Math**: All timestamps are stored in UTC, with display and reporting based on the user's configured time zone. Money is handled using integer `*_cents` to avoid floating-point inaccuracies.
*   **Simple RBAC**: Explicit `admin`, `reviewer`, and `read_only` roles with helper methods and `before_action` filters for authorization.
*   **Sensitive Data Handling**: Utilizes Rails `credentials` for secrets (like the webhook secret) ensuring they are not committed to source control, following best practices.

## Stack

*   **Ruby**: 3.4.x (recommended, current project uses 3.4.1)
*   **Rails**: 8.x (current project uses 8.1.2)
*   **Database**: PostgreSQL
*   **Background Jobs**: Sidekiq (OSS)
*   **Job Queue/Cache**: Redis (version 6+ is required by `redis-client` gem)
*   **Frontend**: Hotwire (Turbo, Stimulus) - default Rails 8 setup

## Getting Started

### 1. Prerequisites

*   **Ruby**: Install Ruby 3.4.x (e.g., using `rvm` or `rbenv`).
*   **PostgreSQL**: Install PostgreSQL (e.g., via Homebrew on macOS or `apt` on Ubuntu).
*   **Redis (Version 6+ required!)**: Your system's Redis might be too old (e.g., Ubuntu 20.04 defaults to Redis 5). The easiest way to get Redis 6+ locally is via Docker:
    ```bash
    # Stop any old system Redis first (optional, but good practice)
    sudo systemctl stop redis-server 2>/dev/null || sudo service redis stop 2>/dev/null || true

    # Stop and remove any previous Docker container with the same name
    sudo docker stop dispute_queue_redis 2>/dev/null || true
    sudo docker rm dispute_queue_redis 2>/dev/null || true

    # Run Redis 7 in Docker on port 6379
    sudo docker run -d --name dispute_queue_redis -p 6379:6379 redis:7-alpine

    # Verify it's running (should show a container ID)
    sudo docker ps | grep dispute_queue_redis
    # Test connection (should return PONG)
    redis-cli -h localhost PING
    ```
    *If you get `permission denied` errors with docker, ensure your user is in the `docker` group or prefix commands with `sudo`.*.

### 2. Setup the Application

Navigate to the project root and run the setup script:

```bash
bin/setup
```

This script will:
*   Install all Ruby gems (`bundle install`).
*   Create the PostgreSQL database (`bin/rails db:create`).
*   Run database migrations (`bin/rails db:migrate`).
*   Create a default `admin` user (`admin@example.com` with password `password`, time zone `Etc/UTC`) if one doesn't already exist.

### 3. Running the Application

In separate terminal windows, start the Rails server and Sidekiq worker:

```bash
# Terminal 1: Start Rails server
bin/rails s

# Terminal 2: Start Sidekiq worker
bundle exec sidekiq
```

Ensure your Redis Docker container (or system Redis 6+) is running in the background as per the prerequisites.

### 4. Sending Sample Webhook Events

To allow the application to receive webhooks, you first need to configure the `webhook_secret` in Rails credentials:

1.  **Open Rails Credentials for editing**: Run `EDITOR=vi bin/rails credentials:edit` (or `EDITOR=nano`) in your terminal.
2.  **Add the secret**: Add `webhook_secret: super_secret_webhook_key` to the `credentials.yml.enc` file and save it. This secret should match the default used in the script below.

Use the provided Bash script to simulate incoming dispute webhook events. By default, it sends a sequence of 'opened', 'updated', and 'closed' events. The script automatically uses `super_secret_webhook_key` for convenience.

Alternatively, you can override the script's webhook secret by setting the `WEBHOOK_SECRET` environment variable (e.g., `WEBHOOK_SECRET="my_custom_secret" bash script/post_dispute_webhook.sh`).

```bash
# Send all event types (default)
bash script/post_dispute_webhook.sh "ch_full_flow_1" "dp_full_flow_1"

# Send only the 'dispute.opened' event
bash script/post_dispute_webhook.sh "ch_opened_2" "dp_opened_2" "dispute.opened"

# Send only the 'dispute.updated' event
bash script/post_dispute_webhook.sh "ch_updated_3" "dp_updated_3" "dispute.updated"

# Send only the 'dispute.closed' event
bash script/post_dispute_webhook.sh "ch_closed_4" "dp_closed_4" "dispute.closed"
```


### 5. Accessing the Admin UI & Reports

Open your web browser and navigate to `http://localhost:3000/`.

**Login:**
*   **Email**: `admin@example.com`
*   **Password**: `password`

**Admin Dashboard:**
*   **Dispute Queue**: `http://localhost:3000/admin/disputes`
    *   View active disputes, filter by status.
    *   Click on a dispute to see its details, audit trail (`CaseActions`), update its status, and add evidence.

**Reports:**
*   **Daily Dispute Volume**: `http://localhost:3000/admin/reports/daily_dispute_volume`
    *   Shows daily counts and total amounts for disputes opened within a date range.
    *   Supports `?from=YYYY-MM-DD&to=YYYY-MM-DD` query parameters.
    *   JSON output available by appending `.json` to the URL (e.g., `/admin/reports/daily_dispute_volume.json`).
*   **Time To Decision**: `http://localhost:3000/admin/reports/time_to_decision`
    *   Displays p50/p90 duration from `opened_at` to `closed_at` for 'won' or 'lost' disputes, grouped by week.
    *   Supports `?from=YYYY-MM-DD&to=YYYY-MM-DD` query parameters.
    *   JSON output available by appending `.json` to the URL.

### 6. Creating Users with Specific Roles

To create users for different RBAC roles (admin, reviewer, read_only), use the Rake task:

```bash
bin/rails users:create[email,password,role,time_zone]
# Example: Create a reviewer user
bin/rails users:create[reviewer@example.com,reviewpass,reviewer,America/Los_Angeles]
```

### Key Decisions & Rationale (Walkthrough Talking Points)

This section outlines the significant design choices and their justifications, useful for a walkthrough:

*   **Idempotency Strategy**: Explains the `WebhookEvent` model and `event_key` for preventing duplicate processing and handling out-of-order events. Discuss tradeoffs (e.g., storing raw payload vs. just keying).
*   **Dispute State Machine**: Rationale behind `open → needs_evidence → awaiting_decision → won|lost` and the ability to reopen. Emphasize `Dispute#transition_to!` for encapsulating logic and creating `CaseAction` audit entries.
*   **Time Zones & Money Math**: Justification for UTC storage, `User.time_zone` for display, and integer `*_cents` for precision. Highlight `ApplicationHelper` methods (`display_time_in_zone`, `format_money`).
*   **Thin Controllers (Service Objects)**: Explain how `Reports::DailyDisputeVolume` and `Reports::TimeToDecision` encapsulate complex reporting logic, keeping `Admin::ReportsController` focused on orchestration and authorization. Benefits include SRP, reusability, and testability.
*   **RBAC Implementation**: Describe the simple `User#role` column, `ApplicationController` helpers (`require_login`, `require_role`), and their application in controllers to gate access.
*   **Evidence Handling**: Details the `Evidence` model, `metadata` JSONB for flexibility (note, file path/name), and the simplified local-only file reference approach.

## Contributing

Feel free to contribute by opening issues or pull requests!
# Dispute-Review
# Dispute-Review
# Dispute-Review
