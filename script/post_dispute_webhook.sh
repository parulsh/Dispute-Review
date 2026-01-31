#!/usr/bin/env bash

set -euo pipefail

WEBHOOK_SECRET=${WEBHOOK_SECRET:-super_secret_webhook_key}
BASE_URL=${BASE_URL:-http://localhost:3000}

CHARGE_ID=${1:-"ch_123"}
DISPUTE_ID=${2:-"dp_123"}
EVENT_TO_SEND=${3:-"all"}

now_iso() {
  date -u +"%Y-%m-%dT%H:%M:%SZ"
}

if [[ "$EVENT_TO_SEND" == "all" || "$EVENT_TO_SEND" == "dispute.opened" ]]; then
echo "Posting dispute.opened event..."
curl -sS -X POST "$BASE_URL/webhooks/disputes" \
  -H "Content-Type: application/json" \
  -H "X-Webhook-Secret: $WEBHOOK_SECRET" \
  -d "$(cat <<JSON
{
  "charge_external_id": "$CHARGE_ID",
  "dispute_external_id": "$DISPUTE_ID",
  "amount_cents": 1000,
  "currency": "USD",
  "status": "open",
  "event_type": "dispute.opened",
  "occurred_at": "$(now_iso)"
}
JSON
)"
fi

if [[ "$EVENT_TO_SEND" == "all" || "$EVENT_TO_SEND" == "dispute.updated" ]]; then
  sleep 1
  echo "Posting dispute.updated event (awaiting_decision)..."
  curl -sS -X POST "$BASE_URL/webhooks/disputes" \
    -H "Content-Type: application/json" \
    -H "X-Webhook-Secret: $WEBHOOK_SECRET" \
    -d "$(cat <<JSON
{
  "charge_external_id": "$CHARGE_ID",
  "dispute_external_id": "$DISPUTE_ID",
  "amount_cents": 1000,
  "currency": "USD",
  "status": "awaiting_decision",
  "event_type": "dispute.updated",
  "occurred_at": "$(now_iso)"
}
JSON
)"
fi

if [[ "$EVENT_TO_SEND" == "all" || "$EVENT_TO_SEND" == "dispute.closed" ]]; then
  sleep 1
  echo "Posting dispute.closed event (won)..."
  curl -sS -X POST "$BASE_URL/webhooks/disputes" \
    -H "Content-Type: application/json" \
    -H "X-Webhook-Secret: $WEBHOOK_SECRET" \
    -d "$(cat <<JSON
{
  "charge_external_id": "$CHARGE_ID",
  "dispute_external_id": "$DISPUTE_ID",
  "amount_cents": 1000,
  "currency": "USD",
  "status": "won",
  "event_type": "dispute.closed",
  "occurred_at": "$(now_iso)"
}
JSON
)"
fi

echo
echo "Done."

