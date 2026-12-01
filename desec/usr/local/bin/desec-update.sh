#!/bin/bash
TOKEN="desec_token"
ZONE="domain"
PREFIX="ipv4_prefix"
STATEFILE="/var/lib/desec-last-ip"

CURRENT=$(curl -s https://api.ipify.org)
[[ -z "$CURRENT" ]] && exit 0
[[ "$CURRENT" == "$(cat "$STATEFILE" 2>/dev/null)" ]] && exit 0

RRSETS=$(curl -s \
  -H "Authorization: Token $TOKEN" \
  "https://desec.io/api/v1/domains/$ZONE/rrsets/?type=A")

SUBNAMES=$(echo "$RRSETS" | jq -r \
  --arg p "$PREFIX" \
  '.[] | select(.records[] | startswith($p)) | .subname')

[[ -z "$SUBNAMES" ]] && exit 0

for SUB in $SUBNAMES; do
  curl -s -X PATCH \
    -H "Authorization: Token $TOKEN" \
    -H "Content-Type: application/json" \
    -d "[{\"subname\": \"$SUB\", \"type\": \"A\", \"ttl\": 3600, \"records\": [\"$CURRENT\"]}]" \
    "https://desec.io/api/v1/domains/$ZONE/rrsets/" > /dev/null
  logger -t desec-update "Updated ${SUB:-@}.$ZONE to $CURRENT"
done

echo "$CURRENT" > "$STATEFILE"
logger -t desec-update "IP changed to $CURRENT"
