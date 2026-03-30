#!/bin/bash
# Porkbun DDNS updater for atelierlamontagne.ca
# Runs via cron, updates the A record when the public IP changes.
# Requires: curl, jq
# Config: /etc/porkbun-ddns.env

ENV_FILE="/etc/porkbun-ddns.env"

if [ ! -f "$ENV_FILE" ]; then
  echo "ERROR: $ENV_FILE not found. Create it with PORKBUN_API_KEY and PORKBUN_SECRET_KEY."
  exit 1
fi

source "$ENV_FILE"

DOMAIN="atelierlamontagne.ca"
SUBDOMAIN=""          # empty = root (@), or set to e.g. "www"
RECORD_TYPE="A"
CACHE_FILE="/tmp/porkbun-ddns-last-ip.txt"

# Get current public IP
CURRENT_IP=$(curl -s https://api.ipify.org)

if [ -z "$CURRENT_IP" ]; then
  echo "ERROR: Could not retrieve public IP."
  exit 1
fi

# Compare with last known IP
LAST_IP=""
[ -f "$CACHE_FILE" ] && LAST_IP=$(cat "$CACHE_FILE")

if [ "$CURRENT_IP" = "$LAST_IP" ]; then
  exit 0  # No change, nothing to do
fi

echo "[$(date)] IP changed: $LAST_IP -> $CURRENT_IP"

# Get existing record ID from Porkbun
RESPONSE=$(curl -s -X POST "https://api.porkbun.com/api/json/v3/dns/retrieve/${DOMAIN}" \
  -H "Content-Type: application/json" \
  -d "{\"secretapikey\":\"${PORKBUN_SECRET_KEY}\",\"apikey\":\"${PORKBUN_API_KEY}\"}")

if [ "$(echo "$RESPONSE" | jq -r '.status')" != "SUCCESS" ]; then
  echo "ERROR: Could not retrieve DNS records: $RESPONSE"
  exit 1
fi

RECORD_ID=$(echo "$RESPONSE" | jq -r --arg type "$RECORD_TYPE" --arg name "$SUBDOMAIN" \
  '.records[] | select(.type == $type and ((.name == $name) or (.name == "" and $name == ""))) | .id' | head -1)

if [ -z "$RECORD_ID" ]; then
  # No existing record — create it
  echo "[$(date)] Creating new $RECORD_TYPE record..."
  curl -s -X POST "https://api.porkbun.com/api/json/v3/dns/create/${DOMAIN}" \
    -H "Content-Type: application/json" \
    -d "{\"secretapikey\":\"${PORKBUN_SECRET_KEY}\",\"apikey\":\"${PORKBUN_API_KEY}\",\"name\":\"${SUBDOMAIN}\",\"type\":\"${RECORD_TYPE}\",\"content\":\"${CURRENT_IP}\",\"ttl\":\"600\"}"
else
  # Update existing record
  echo "[$(date)] Updating record ID $RECORD_ID..."
  curl -s -X POST "https://api.porkbun.com/api/json/v3/dns/edit/${DOMAIN}/${RECORD_ID}" \
    -H "Content-Type: application/json" \
    -d "{\"secretapikey\":\"${PORKBUN_SECRET_KEY}\",\"apikey\":\"${PORKBUN_API_KEY}\",\"name\":\"${SUBDOMAIN}\",\"type\":\"${RECORD_TYPE}\",\"content\":\"${CURRENT_IP}\",\"ttl\":\"600\"}"
fi

echo "$CURRENT_IP" > "$CACHE_FILE"
echo "[$(date)] Done."
