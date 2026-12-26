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

# --- Web UI dark theme -------------------------------------------------
# Every admin page already loads bootstrap/css/main.css, so the whole
# UI can be re-themed by appending overrides to that one file instead
# of touching any .asp template (no risk of missing a page, no risk
# of breaking markup). Pure CSS, additive only, cascade does the rest.
# Idempotent: skipped if the marker is already present (re-runs, or
# upstream already shipping it) or if the file isn't where expected.
MAIN_CSS=padavan-ng/trunk/user/www/n56u_ribbon_fixed/bootstrap/css/main.css
if [[ ! -f "$MAIN_CSS" ]]; then
  MAIN_CSS=$(find padavan-ng/trunk/user/www -type f -path '*/bootstrap/css/main.css' 2>/dev/null | head -n1)
fi

if [[ -n "${MAIN_CSS:-}" && -f "$MAIN_CSS" ]]; then
  if grep -q "dark-mode-override" "$MAIN_CSS"; then
    echo "dark theme already present in $MAIN_CSS — skipping"
  else
    cat >> "$MAIN_CSS" <<'CSS'

/* === dark-mode-override: Linux/open-source-style dark theme === */
body, body.body_iframe {
  background-color: #181818 !important;
  color: #d8d8d8;
}
::selection { background: #1793d1; color: #fff; }
a { color: #4db8ff; }
a:hover, a:focus { color: #1793d1; }
h1, h2, h3, h4, h5, h6, legend { color: #e8e8e8; border-color: #333; }
hr { border-top: 1px solid #000; border-bottom: 1px solid #333; }
.muted, small, .help-block, .help-inline { color: #999 !important; }
code, pre, kbd {
  background-color: #1f1f1f;
  color: #d8d8d8;
  border-color: #333;
}

/* panels / cards */
.box, .well, .popup_bar_bg, .popup_bg {
  background-color: #212121 !important;
  color: #d8d8d8;
  border-color: #000;
}
.box h2.box_head {
  background-color: #262626;
  border-color: #000;
}
.box.grad_colour_dark_blue h2.box_head { background-color: #145a86; }

/* nav / sidebar — replace the light gradients with flat dark fills */
.grad_grey, .bar_nav ul a, .side_nav ul a, .bar_nav ul, .side_nav ul, .drop_box {
  background: #1d1d1d !important;
  filter: none;
  border-color: #000;
}
.grad_grey_reverse, .bar_nav ul li:hover > a, .side_nav ul li:hover > a, .side_nav ul li.active > a {
  background: #1793d1 !important;
  filter: none;
  color: #fff;
}
.side_nav ul li a, .bar_nav ul li a { color: #c8c8c8; border-color: #000; }
#footer { color: #999 !important; }

/* tables */
table, .table { color: #d8d8d8; }
.table th, .table td { border-top-color: #333 !important; }
.table-striped tbody tr:nth-child(odd) td, .table-striped tbody tr:nth-child(odd) th {
  background-color: #1d1d1d;
}
.table th { background-color: #262626; }
.table-bordered { border-color: #333 !important; }
thead { background-color: #262626; }

/* forms */
input, select, textarea,
input[type="text"], input[type="password"], input[type="number"] {
  background-color: #1a1a1a !important;
  color: #e0e0e0 !important;
  border: 1px solid #3a3a3a !important;
}
input[readonly], textarea[readonly], input[disabled], select[disabled] {
  background-color: #141414 !important;
  color: #888 !important;
}
input:focus, select:focus, textarea:focus {
  border-color: #1793d1 !important;
  box-shadow: 0 0 0 2px rgba(23, 147, 209, 0.25) !important;
}
::placeholder { color: #777; }

/* buttons: keep Bootstrap's shape, darken the chrome */
.btn {
  background-color: #262626;
  background-image: none;
  color: #d8d8d8;
  border-color: #000;
  text-shadow: none;
}
.btn:hover, .btn:focus { background-color: #333; color: #fff; }
.btn-primary, .btn-info {
  background-color: #1793d1;
  background-image: none;
  color: #fff;
  border-color: #0f6ea3;
}
.btn-primary:hover, .btn-info:hover { background-color: #1480b8; }

/* misc chrome */
.modal, .popover, .dropdown-menu {
  background-color: #212121;
  color: #d8d8d8;
  border-color: #000;
}
.modal-header, .modal-footer { border-color: #333; background-color: #1d1d1d; }
.alert { background-color: #262626; color: #d8d8d8; border-color: #3a3a3a; }
.alert-success { background-color: #16331f; border-color: #1e4a2b; color: #b6e6c1; }
.alert-error, .alert-danger { background-color: #3a1818; border-color: #5a2424; color: #f0b6b6; }
.alert-info { background-color: #11384a; border-color: #175a78; color: #b6e0f0; }
.label, .badge { background-color: #3a3a3a; }
.label-important, .badge-important { background-color: #a33; }
.label-success, .badge-success { background-color: #1e7a3c; }
.label-info, .badge-info { background-color: #1793d1; }
#logo { filter: brightness(1.15) grayscale(0.15); }

/* scrollbars (webkit) — cosmetic only, harmless where unsupported */
::-webkit-scrollbar { width: 10px; height: 10px; }
::-webkit-scrollbar-track { background: #181818; }
::-webkit-scrollbar-thumb { background: #3a3a3a; border-radius: 5px; }
::-webkit-scrollbar-thumb:hover { background: #1793d1; }

/* === "CRM dashboard" comfort pass: spacing, cards, bigger clearer controls === */
body, .btn, input, select, textarea, .table {
  font-family: "Segoe UI", "Helvetica Neue", Arial, "Noto Sans", sans-serif;
}

/* turn flat boxes into comfortable, separated cards */
.box {
  border-radius: 8px !important;
  border: 1px solid #000;
  box-shadow: 0 2px 6px rgba(0,0,0,0.35);
  margin-bottom: 22px;
  padding-bottom: 4px;
}
.box h2.box_head {
  border-radius: 8px 8px 0 0 !important;
  padding: 10px 16px !important;
  font-size: 14px;
  letter-spacing: .02em;
}
.box .box_content, .box > div { padding: 14px 16px; }
fieldset { margin-bottom: 14px; }
legend { padding-bottom: 6px; margin-bottom: 14px; border-bottom: 1px solid #333; }

/* more breathing room + clearer rows in tables (status pages, lists, ACLs) */
.table { border-collapse: separate; border-spacing: 0; }
.table th, .table td { padding: 8px 10px !important; }
.table tbody tr:hover td { background-color: #262626 !important; }
.table th { text-transform: uppercase; font-size: 11px; letter-spacing: .04em; color: #9fcbe3; }

/* bigger, more obviously clickable buttons, consistent spacing between them */
.btn {
  padding: 7px 16px !important;
  border-radius: 6px !important;
  font-weight: 600;
  transition: background-color .12s ease, box-shadow .12s ease;
}
.btn + .btn { margin-left: 8px; }
.btn:active { box-shadow: inset 0 1px 3px rgba(0,0,0,.4); }
.btn-primary, .btn-info { box-shadow: 0 1px 2px rgba(0,0,0,.4); }

/* toggle switches: nudge the stock sprite toward the accent colour so
   on/off reads clearly against the new dark background */
div.main_itoggle label.itoggle {
  filter: brightness(1.05) saturate(1.3);
  border-radius: 14px;
}
div.main_itoggle label.ilabel { color: #c8c8c8; }

/* inputs/selects: a touch taller, easier to hit, with a visible label gap */
input[type="text"], input[type="password"], input[type="number"], select {
  padding: 5px 8px !important;
  min-height: 30px;
}
label { color: #c8c8c8; margin-bottom: 4px; }

/* sidebar: a bit more padding per item so the menu doesn't feel cramped */
.side_nav ul li a, .bar_nav ul li a { padding: 8px 14px !important; }
.side_nav ul li.active > a, .bar_nav ul li.active > a { border-left: 3px solid #1793d1; }

/* dashboard summary widgets reuse .box already; give them a slightly
   accented top border so at-a-glance stats stand out like KPI cards */
.box.grad_colour_dark_blue { border-top: 3px solid #1793d1; }
/* === end dark-mode-override === */
CSS
    echo "appended dark theme overrides to $MAIN_CSS"
  fi
else
  echo "WARNING: main.css not found under padavan-ng/trunk/user/www — skipping dark theme, check upstream source layout changed"
fi

# --- Dashboard-style charts --------------------------------------------
# The traffic-monitor pages (daily / last24 / realtime) already draw
# their graphs with Highcharts, themed from a single small options
# file. Replacing that one file is a self-contained, API-only change
# (visual options, not chart logic), so it's safe to overwrite wholesale
# rather than patch line-by-line — unlike defaults.c/main.css there's
# no "existing content to preserve", the whole file IS the theme.
HC_THEME=padavan-ng/trunk/user/www/n56u_ribbon_fixed/bootstrap/js/highcharts_theme.js
if [[ ! -f "$HC_THEME" ]]; then
  HC_THEME=$(find padavan-ng/trunk/user/www -type f -name 'highcharts_theme.js' 2>/dev/null | head -n1)
fi

if [[ -n "${HC_THEME:-}" && -f "$HC_THEME" ]]; then
  cat > "$HC_THEME" <<'JS'
/* Dark, dashboard-style Highcharts theme (replaces stock light theme). */
Highcharts.theme = {
    colors: ['#1793d1', '#50b432', '#ed561b', '#e5c100', '#24cbe5', '#9b6ad6', '#ff9655', '#6af9c4'],
    chart: {
        backgroundColor: '#1d1d1d',
        borderRadius: 8,
        borderWidth: 0,
        plotBackgroundColor: '#212121',
        plotBorderWidth: 0,
        plotShadow: false,
        style: { fontFamily: '"Segoe UI", "Helvetica Neue", Arial, sans-serif' }
    },
    title: { style: { color: '#e8e8e8', fontWeight: 'bold', fontSize: '16px' } },
    subtitle: { style: { color: '#999', fontWeight: 'bold', fontSize: '12px' } },
    xAxis: {
        gridLineWidth: 0,
        lineWidth: 1,
        lineColor: '#3a3a3a',
        tickWidth: 1,
        tickLength: 4,
        tickColor: '#3a3a3a',
        labels: { style: { color: '#a0a0a0', fontSize: '11px' } },
        title: { style: { color: '#9fcbe3', fontWeight: 'bold', fontSize: '12px' } }
    },
    yAxis: {
        gridLineWidth: 1,
        gridLineColor: '#2a2a2a',
        minorGridLineWidth: 0,
        lineWidth: 0,
        tickWidth: 0,
        labels: { style: { color: '#a0a0a0', fontSize: '11px' } },
        title: { style: { color: '#9fcbe3', fontWeight: 'bold', fontSize: '12px' } }
    },
    plotOptions: {
        series: { shadow: false, animation: { duration: 400 } },
        area: {
            fillOpacity: 0.25,
            lineWidth: 2,
            marker: { enabled: false }
        },
        line: { lineWidth: 2, marker: { enabled: false } },
        column: { borderWidth: 0 }
    },
    tooltip: {
        backgroundColor: 'rgba(33, 33, 33, 0.95)',
        borderColor: '#1793d1',
        borderWidth: 1,
        borderRadius: 4,
        style: { color: '#e8e8e8' },
        shadow: false
    },
    legend: {
        backgroundColor: 'transparent',
        borderWidth: 0,
        itemStyle: { color: '#c8c8c8', fontWeight: 'normal', fontSize: '12px' },
        itemHoverStyle: { color: '#fff' },
        itemHiddenStyle: { color: '#555' }
    },
    navigator: { margin: 10 },
    labels: { style: { color: '#9fb' } },
    credits: { style: { color: '#444' } }
};

// Apply the theme
var highchartsOptions = Highcharts.setOptions(Highcharts.theme);
JS
  echo "replaced $HC_THEME with dark dashboard chart theme"
else
  echo "WARNING: highcharts_theme.js not found under padavan-ng/trunk/user/www — skipping chart theme, check upstream source layout changed"
fi

# --- Logo ---------------------------------------------------------------
# Swap in a redesigned wordmark: same "PADAVAN" text and layout slot as
# upstream (150x71, transparent PNG, drop-in replacement — no markup or
# CSS changes needed), but the "V" is redrawn as a minimalist glyph with
# concentric wifi-signal arcs nested inside it. Image copy only, found
# defensively like the other patches above.
LOGO_SRC="assets/padavan_logo.png"
LOGO_DST=padavan-ng/trunk/user/www/n56u_ribbon_fixed/bootstrap/img/padavan_logo.png
if [[ ! -f "$LOGO_DST" ]]; then
  LOGO_DST=$(find padavan-ng/trunk/user/www -type f -name 'padavan_logo.png' 2>/dev/null | head -n1)
fi

if [[ -f "$LOGO_SRC" && -n "${LOGO_DST:-}" && -f "$LOGO_DST" ]]; then
  cp "$LOGO_SRC" "$LOGO_DST"
  echo "replaced $LOGO_DST with redesigned wifi-in-V logo"
else
  echo "WARNING: $LOGO_SRC or upstream padavan_logo.png not found — skipping logo swap, check paths"
fi
