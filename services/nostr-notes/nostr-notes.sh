# Publishes the note approved for today, once. Does nothing if there is none.
# QUEUE and RELAYS are set by the Nix wrapper.

today="$(date +%F)"
note="$QUEUE/$today.txt"

if [[ -e $STATE_DIRECTORY/paused ]]; then
  echo "Paused; not posting."
  exit 0
fi
if [[ -e $STATE_DIRECTORY/$today.posted ]]; then
  echo "Already posted today."
  exit 0
fi
if [[ ! -s $note ]]; then
  echo "No approved note for $today."
  exit 0
fi
if ((10#$(date +%H) >= 21)); then
  echo "It is too late in the evening; skipping today."
  exit 0
fi

# Sign once and keep the event. A retry sends the same event, which relays
# recognise, so it cannot create a second post.
event="$STATE_DIRECTORY/$today.json"
if [[ ! -s $event ]]; then
  content="$(cat "$note")"
  if [[ ${content,,} == *nsec1* ]]; then
    echo "The note contains a private key; refusing to post it." >&2
    # Retrying cannot help.
    exit 0
  fi
  # Pass the key through the environment, since arguments are visible to other users.
  NOSTR_SECRET_KEY="$(tr -d '[:space:]' <"$CREDENTIALS_DIRECTORY/nsec")"
  # Without a valid key, nak would sign with a default key of its own.
  if [[ ! $NOSTR_SECRET_KEY =~ ^nsec1[a-z0-9]{58}$ ]]; then
    echo "The installed key is not a valid nsec." >&2
    exit 1
  fi
  export NOSTR_SECRET_KEY
  nak event -k 1 -c "$content" </dev/null >"$event.tmp"
  unset NOSTR_SECRET_KEY
  if [[ "$(jq -r .content "$event.tmp")" != "$content" ]]; then
    echo "The signed note differs from the approved text; not posting." >&2
    exit 1
  fi
  mv "$event.tmp" "$event"
fi

id="$(jq -er .id "$event")"
accepted=0
for relay in $RELAYS; do
  timeout 30 nak event "$relay" <"$event" >/dev/null 2>&1 || true
  # Read the post back rather than trusting the publish command.
  if [[ -n "$(timeout 30 nak req -i "$id" "$relay" </dev/null 2>/dev/null)" ]]; then
    echo "On $relay"
    accepted=$((accepted + 1))
  else
    echo "Not on $relay" >&2
  fi
done
if ((accepted == 0)); then
  echo "No relay has the post; systemd will retry." >&2
  exit 1
fi
touch "$STATE_DIRECTORY/$today.posted"
echo "Posted $(nak encode nevent "$id" </dev/null)"
