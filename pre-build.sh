#!/usr/bin/env bash
# Ship secure/light defaults out of the box so they don't have to be
# fixed by hand after every flash. Runs after upstream sources are
# checked out, before build_firmware.sh (see Build firmware.yml).
#
# Best-effort source patch: if upstream's defaults.c layout has
# changed, a line below silently fails to match and the build still
# succeeds — check this step's log for "WARNING: pattern ... not
# found" and verify the setting by hand in the web UI after flashing.
set -u
DEFAULTS=padavan-ng/trunk/user/shared/defaults.c

patch_default() {
  local key="$1" old="$2" new="$3"
  if grep -Eq "\"$key\"[[:space:]]*,[[:space:]]*\"$old\"" "$DEFAULTS"; then
    sed -i -E "s/(\"$key\"[[:space:]]*,[[:space:]]*)\"$old\"/\1\"$new\"/" "$DEFAULTS"
    echo "patched default: $key $old -> $new"
  else
    echo "WARNING: pattern for $key=\"$old\" not found in $DEFAULTS — left unchanged, check manually after flashing"
  fi
}

if [[ -f "$DEFAULTS" ]]; then
  patch_default upnp_enable_x 1 0   # UPnP off by default: one less always-listening WAN-adjacent service
  patch_default ether_green   1 0   # Green Ethernet off: avoids link renegotiation slowdowns on gigabit LAN
  patch_default ip6_ppe_on    0 1   # hardware-offload IPv6 instead of routing it in software (no-op if IPv6 unused)
else
  echo "WARNING: $DEFAULTS not found — skipping default patches, check upstream source layout changed"
fi
