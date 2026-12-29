# Usage: nostr-gm preview [YYYY-MM-DD]   print a day's post; never publishes
#        nostr-gm post                   publish today's post once (run by systemd)
# QUOTES, IMAGES and RELAYS are set by the Nix wrapper.

mode="${1:-preview}"
today="$(date +%F)"
day="$today"
if [[ $mode == preview ]]; then day="${2:-$today}"; fi
n=$(($(date -u -d "$day" +%s) / 86400))

# Step through each list so neighbouring days differ. The list lengths should
# not be multiples of the step (17 or 23), or some entries would never appear.
quote="$(jq -c --argjson n "$n" '.[($n * 17) % length]' "$QUOTES")"

# Use the first reachable picture, starting from the day's own.
image=""
for try in 0 1 2 3 4; do
  candidate="$(jq -c --argjson n "$((n + try))" '.[($n * 23) % length]' "$IMAGES")"
  if curl -fsSL -m 20 -o /dev/null "$(jq -r .url <<<"$candidate")"; then
    image="$candidate"
    break
  fi
done
if [[ -z $image ]]; then
  echo "No picture could be reached." >&2
  exit 1
fi

greetings=("GM ☕" "GM Nostr! ⚡" "GM 🌅" "Good morning, Nostr! ☀️")
closings=("" "Make it a great one today." "" "Have a great day, everyone." "")
closing="${closings[n % ${#closings[@]}]}"
url="$(jq -r .url <<<"$image")"
alt="$(jq -r '"\(.title), by \(.artist)"' <<<"$image")"
content="${greetings[n % ${#greetings[@]}]}

$(jq -r '"\"\(.text)\" — \(.author)"' <<<"$quote")${closing:+

$closing}

$url"

if [[ $mode == preview ]]; then
  printf '%s\n\n[Picture: %s]\n' "$content" "$alt"
  exit 0
elif [[ $mode != post ]]; then
  echo "Unknown command: $mode" >&2
  exit 2
fi

if [[ -e $STATE_DIRECTORY/paused ]]; then
  echo "Paused; not posting."
  exit 0
fi
if [[ -e $STATE_DIRECTORY/$today.posted ]]; then
  echo "Already posted today."
  exit 0
fi
# A server that was off all morning should not say good morning at night.
if ((10#$(date +%H) >= 12)); then
  echo "It is already afternoon; skipping today."
  exit 0
fi

# Sign once and keep the event. A retry sends the same event, which relays
# recognise, so it cannot create a second post.
event="$STATE_DIRECTORY/$today.json"
if [[ ! -s $event ]]; then
  # Pass the key through the environment, since arguments are visible to other users.
  NOSTR_SECRET_KEY="$(tr -d '[:space:]' <"$CREDENTIALS_DIRECTORY/nsec")"
  # Without a valid key, nak would sign with a default key of its own.
  if [[ ! $NOSTR_SECRET_KEY =~ ^nsec1[a-z0-9]{58}$ ]]; then
    echo "The installed key is not a valid nsec." >&2
    exit 1
  fi
  export NOSTR_SECRET_KEY
  nak event -k 1 -c "$content" \
    -t "imeta=url $url;m image/jpeg;alt ${alt//;/,}" </dev/null >"$event.tmp"
  unset NOSTR_SECRET_KEY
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
