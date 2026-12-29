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

# Shared lookup used by every patch step below: prefer the known path,
# fall back to a search by filename if upstream ever moves it (theme
# reorg, directory rename, etc.) so one moved file doesn't take every
# later step down with it — each step still checks its own result and
# warns+skips on its own if even the fallback comes up empty.
locate_file() {
  local primary="$1" name="$2"
  if [[ -f "$primary" ]]; then
    printf '%s\n' "$primary"
  else
    find padavan-ng/trunk/user/www -type f -name "$name" 2>/dev/null | head -n1
  fi
}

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
MAIN_CSS=$(locate_file padavan-ng/trunk/user/www/n56u_ribbon_fixed/bootstrap/css/main.css main.css)

if [[ -n "${MAIN_CSS:-}" && -f "$MAIN_CSS" ]]; then
  if grep -q "dark-mode-override" "$MAIN_CSS"; then
    echo "dark theme already present in $MAIN_CSS — skipping"
  else
    cat >> "$MAIN_CSS" <<'CSS'

/* === dark-mode-override: liquid-glass theme ===
   Token system:
     bg-void     #0a0e13   base canvas
     bg-glow-a   #1c6fb0   ambient blob, cool blue
     bg-glow-b   #0e8a72   ambient blob, signal teal
     glass       rgba(255,255,255,.055)   panel fill
     glass-hi    rgba(255,255,255,.09)    panel fill, hovered/active
     glass-line  rgba(255,255,255,.14)    panel border
     ink         #eaf2f7   primary text
     ink-dim     #93a6b2   secondary text
     accent      #2ea6ec   interactive accent (brighter than old #1793d1)
   Layout: fixed ambient gradient behind everything; content sits in
   translucent, blurred panels so the glow reads through the blur.
   === */

html { background: #0a0e13; }
body, body.body_iframe {
  background-color: transparent !important;
  color: #eaf2f7;
  position: relative;
}
/* ambient light behind the glass — without this the blur has nothing
   to diffuse and the panels just look grey */
body::before {
  content: "";
  position: fixed;
  inset: 0;
  z-index: -1;
  background:
    radial-gradient(ellipse 900px 650px at 12% -8%, rgba(28,111,176,0.38), transparent 60%),
    radial-gradient(ellipse 800px 600px at 108% 18%, rgba(14,138,114,0.30), transparent 60%),
    radial-gradient(ellipse 1000px 800px at 50% 115%, rgba(28,111,176,0.16), transparent 65%),
    #0a0e13;
}
::selection { background: #2ea6ec; color: #fff; }
a { color: #6cc4f2; }
a:hover, a:focus { color: #2ea6ec; }
h1, h2, h3, h4, h5, h6, legend { color: #f2f7fa; border-color: rgba(255,255,255,.12); }
hr { border-top: 1px solid rgba(0,0,0,.4); border-bottom: 1px solid rgba(255,255,255,.08); }
.muted, small, .help-block, .help-inline { color: #93a6b2 !important; }
code, pre, kbd {
  background-color: rgba(0,0,0,.35);
  color: #d8e3ea;
  border-color: rgba(255,255,255,.12);
}
body, .btn, input, select, textarea, .table {
  font-family: "Segoe UI", "Helvetica Neue", Arial, "Noto Sans", sans-serif;
}

/* === glass panels === */
.box, .well, .popup_bar_bg, .popup_bg {
  background: rgba(255,255,255,.055) !important;
  -webkit-backdrop-filter: blur(22px) saturate(140%);
  backdrop-filter: blur(22px) saturate(140%);
  color: #eaf2f7;
  border: 1px solid rgba(255,255,255,.14);
  border-radius: 16px !important;
  box-shadow: 0 8px 28px rgba(0,0,0,.32), inset 0 1px 0 rgba(255,255,255,.07);
  margin-bottom: 22px;
  padding-bottom: 4px;
  overflow: hidden;
}
/* browsers without backdrop-filter (older/embedded webviews): solid
   fallback so text stays readable instead of floating on a see-through box */
@supports not ((backdrop-filter: blur(1px)) or (-webkit-backdrop-filter: blur(1px))) {
  .box, .well, .popup_bar_bg, .popup_bg, .modal, .popover, .dropdown-menu {
    background-color: #141a21 !important;
  }
}
.box h2.box_head {
  background: rgba(255,255,255,.05);
  border-bottom: 1px solid rgba(255,255,255,.1);
  border-radius: 16px 16px 0 0 !important;
  padding: 11px 18px !important;
  font-size: 14px;
  font-weight: 600;
  letter-spacing: .01em;
}
.box.grad_colour_dark_blue h2.box_head { background: rgba(46,166,236,.18); }
.box.grad_colour_dark_blue { border-top: 2px solid #2ea6ec; }
.box .box_content, .box > div { padding: 14px 18px; }
fieldset { margin-bottom: 14px; }
legend { padding-bottom: 6px; margin-bottom: 14px; border-bottom: 1px solid rgba(255,255,255,.1); }

/* nav / sidebar — glass rail rather than a flat fill */
.grad_grey, .bar_nav ul a, .side_nav ul a, .bar_nav ul, .side_nav ul, .drop_box {
  background: rgba(255,255,255,.04) !important;
  -webkit-backdrop-filter: blur(18px);
  backdrop-filter: blur(18px);
  filter: none;
  border-color: rgba(255,255,255,.1);
}
.grad_grey_reverse, .bar_nav ul li:hover > a, .side_nav ul li:hover > a, .side_nav ul li.active > a {
  background: rgba(46,166,236,.28) !important;
  filter: none;
  color: #fff;
}
.side_nav ul li a, .bar_nav ul li a { color: #c3d2db; border-color: rgba(255,255,255,.08); padding: 9px 14px !important; }
.side_nav ul li.active > a, .bar_nav ul li.active > a { border-left: 3px solid #2ea6ec; }
#footer { color: #93a6b2 !important; }

/* tables — calm rows, sentence-case headers (not shouting caps) */
table, .table { color: #eaf2f7; border-collapse: separate; border-spacing: 0; }
.table th, .table td { border-top-color: rgba(255,255,255,.08) !important; padding: 9px 10px !important; }
/* Bootstrap's own rule stripes :nth-child(even) with a near-white
   #f9f9f9 — override that exact selector (not :odd, which never
   collided with it) or the stripe shows through as a glaring white
   band. Go darker than the panel, not lighter, so it still reads as
   "alternate row" on a dark glass surface. */
.table-striped tbody tr:nth-child(even) td, .table-striped tbody tr:nth-child(even) th {
  background-color: rgba(0,0,0,.22) !important;
}
.table-striped tbody tr:nth-child(odd) td, .table-striped tbody tr:nth-child(odd) th {
  background-color: transparent;
}
.table tbody tr:hover td { background-color: rgba(46,166,236,.09) !important; }
.table th {
  background: rgba(255,255,255,.05);
  font-size: 12px;
  letter-spacing: .01em;
  color: #9fcbe3;
  font-weight: 600;
}
.table-bordered { border-color: rgba(255,255,255,.1) !important; }
thead { background: rgba(255,255,255,.05); }

/* forms — pill fields, clear focus ring */
input, select, textarea,
input[type="text"], input[type="password"], input[type="number"] {
  background-color: rgba(0,0,0,.28) !important;
  color: #eaf2f7 !important;
  border: 1px solid rgba(255,255,255,.16) !important;
  border-radius: 10px !important;
  padding: 6px 12px !important;
  min-height: 32px;
}
input[readonly], textarea[readonly], input[disabled], select[disabled] {
  background-color: rgba(0,0,0,.18) !important;
  color: #7a8a95 !important;
}
input:focus, select:focus, textarea:focus {
  border-color: #2ea6ec !important;
  box-shadow: 0 0 0 3px rgba(46,166,236,.22) !important;
}
::placeholder { color: #6d808c; }
label { color: #c3d2db; margin-bottom: 4px; }

/* buttons — pill-shaped, glassy chrome with a bright accent for primary actions */
.btn {
  background: rgba(255,255,255,.07);
  background-image: none;
  color: #eaf2f7;
  border: 1px solid rgba(255,255,255,.14);
  border-radius: 999px !important;
  padding: 7px 18px !important;
  font-weight: 600;
  text-shadow: none;
  transition: background-color .12s ease, box-shadow .12s ease, transform .08s ease;
}
.btn + .btn { margin-left: 8px; }
.btn:hover, .btn:focus { background: rgba(255,255,255,.13); color: #fff; }
.btn:active { transform: scale(.97); }
.btn-primary, .btn-info {
  background: linear-gradient(180deg, #3cb4f5, #2177b8);
  background-image: linear-gradient(180deg, #3cb4f5, #2177b8);
  color: #fff;
  border-color: rgba(255,255,255,.2);
  box-shadow: 0 3px 10px rgba(46,166,236,.35);
}
.btn-primary:hover, .btn-info:hover { background: linear-gradient(180deg, #4dbdf7, #2583c6); background-image: linear-gradient(180deg, #4dbdf7, #2583c6); }

/* misc chrome */
.modal, .popover, .dropdown-menu {
  background: rgba(20,26,33,.72);
  -webkit-backdrop-filter: blur(26px) saturate(150%);
  backdrop-filter: blur(26px) saturate(150%);
  color: #eaf2f7;
  border: 1px solid rgba(255,255,255,.14);
  border-radius: 14px;
}
.modal-header, .modal-footer { border-color: rgba(255,255,255,.1); background: transparent; }
.alert { background: rgba(255,255,255,.06); color: #eaf2f7; border: 1px solid rgba(255,255,255,.14); border-radius: 12px; }
.alert-success { background: rgba(28,158,92,.16); border-color: rgba(28,158,92,.35); color: #b9ecc9; }
.alert-error, .alert-danger { background: rgba(214,72,72,.16); border-color: rgba(214,72,72,.35); color: #f5c2c2; }
.alert-info { background: rgba(46,166,236,.14); border-color: rgba(46,166,236,.32); color: #bfe6fb; }
.label, .badge { background-color: rgba(255,255,255,.12); border-radius: 999px; }
.label-important, .badge-important { background-color: #c23f3f; }
.label-success, .badge-success { background-color: #1e9e52; }
.label-info, .badge-info { background-color: #2ea6ec; }
#logo { filter: brightness(1.1) saturate(1.05); }

/* toggle switches: brighten to read clearly against glass, and give the
   knob a quick settle animation instead of a hard snap */
div.main_itoggle label.itoggle {
  filter: brightness(1.08) saturate(1.3);
  border-radius: 14px;
  transition: filter .12s ease;
}
div.main_itoggle label.itoggle:active { filter: brightness(1.25) saturate(1.4); }
div.main_itoggle label.ilabel { color: #c3d2db; }

/* === micro-interactions: press/hover/focus feedback so controls feel
   alive instead of static. Pure CSS, no JS dependency, safe on any page
   that loads this stylesheet (every admin page already does). === */
.btn, .side_nav ul li a, .bar_nav ul li a {
  transition: background-color .12s ease, box-shadow .12s ease,
              transform .08s ease, border-color .12s ease;
}
.box {
  transition: box-shadow .15s ease, transform .15s ease;
}
.box:hover {
  box-shadow: 0 10px 32px rgba(0,0,0,.4), inset 0 1px 0 rgba(255,255,255,.08);
}
a:focus-visible, .btn:focus-visible, input:focus-visible, select:focus-visible,
.side_nav ul li a:focus-visible, .bar_nav ul li a:focus-visible {
  outline: 2px solid #2ea6ec;
  outline-offset: 2px;
}

/* help badge: a small "what does this do" marker next to any option.
   Hover/focus reveals the detail — works with zero JS anywhere this
   stylesheet loads. A page may additionally include help_engine.js to
   make the reveal persist on tap (touch devices have no hover). */
.help-badge {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 16px;
  height: 16px;
  margin-left: 6px;
  border-radius: 50%;
  background: rgba(255,255,255,.12);
  border: 1px solid rgba(255,255,255,.22);
  color: #9fcbe3;
  font-size: 11px;
  font-weight: 700;
  font-style: normal;
  line-height: 1;
  cursor: help;
  text-decoration: none;
  vertical-align: middle;
  transition: background-color .12s ease, color .12s ease, transform .08s ease;
}
.help-badge:hover, .help-badge:focus-visible, .help-badge.open {
  background: #2ea6ec;
  color: #fff;
  transform: scale(1.08);
}
.help-detail {
  display: none;
  margin: 6px 0 12px;
  padding: 9px 13px;
  background: rgba(255,255,255,.05);
  border-left: 3px solid #2ea6ec;
  border-radius: 0 10px 10px 0;
  color: #c3d2db;
  font-size: 12.5px;
  line-height: 1.5;
}
.help-detail .help-rec { color: #7fe6c2; font-weight: 600; }
/* no-JS fallback: reveal on hover/focus, for markup where the badge and
   its detail panel are direct siblings */
.help-badge:hover + .help-detail,
.help-badge:focus-visible + .help-detail { display: block; }
/* same, but for the more common case of badge nested in a label/row and
   the detail placed after that row (modern browsers only — :has()) */
.form-row:has(.help-badge:hover) + .help-detail,
.form-row:has(.help-badge:focus-visible) + .help-detail,
.toggle-row:has(.help-badge:hover) + .help-detail,
.toggle-row:has(.help-badge:focus-visible) + .help-detail { display: block; }
/* JS-enhanced state (help_engine.js, where a page includes it): tap-to-pin */
.help-detail.open { display: block; animation: help-fade-in .15s ease; }
@keyframes help-fade-in {
  from { opacity: 0; transform: translateY(-3px); }
  to   { opacity: 1; transform: translateY(0); }
}

/* scrollbars (webkit) — cosmetic only, harmless where unsupported */
::-webkit-scrollbar { width: 10px; height: 10px; }
::-webkit-scrollbar-track { background: transparent; }
::-webkit-scrollbar-thumb { background: rgba(255,255,255,.18); border-radius: 5px; }
::-webkit-scrollbar-thumb:hover { background: #2ea6ec; }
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
HC_THEME=$(locate_file padavan-ng/trunk/user/www/n56u_ribbon_fixed/bootstrap/js/highcharts_theme.js highcharts_theme.js)

if [[ -n "${HC_THEME:-}" && -f "$HC_THEME" ]]; then
  cat > "$HC_THEME" <<'JS'
/* Liquid-glass Highcharts theme: translucent chart/plot/tooltip surfaces
   so charts read as part of the glass panel they sit in, not a separate
   solid box dropped on top of it. */
Highcharts.theme = {
    colors: ['#2ea6ec', '#2fd19d', '#e5c100', '#ed561b', '#9b6ad6', '#6af9c4', '#ff9655', '#e24d9b'],
    chart: {
        backgroundColor: 'transparent',
        borderRadius: 12,
        borderWidth: 0,
        plotBackgroundColor: 'rgba(255,255,255,0.03)',
        plotBorderWidth: 0,
        plotShadow: false,
        style: { fontFamily: '"Segoe UI", "Helvetica Neue", Arial, sans-serif' }
    },
    title: { style: { color: '#f2f7fa', fontWeight: '600', fontSize: '16px' } },
    subtitle: { style: { color: '#93a6b2', fontWeight: 'normal', fontSize: '12px' } },
    xAxis: {
        gridLineWidth: 0,
        lineWidth: 1,
        lineColor: 'rgba(255,255,255,0.14)',
        tickWidth: 1,
        tickLength: 4,
        tickColor: 'rgba(255,255,255,0.14)',
        labels: { style: { color: '#9fb3bf', fontSize: '11px' } },
        title: { style: { color: '#9fcbe3', fontWeight: '600', fontSize: '12px' } }
    },
    yAxis: {
        gridLineWidth: 1,
        gridLineColor: 'rgba(255,255,255,0.08)',
        minorGridLineWidth: 0,
        lineWidth: 0,
        tickWidth: 0,
        labels: { style: { color: '#9fb3bf', fontSize: '11px' } },
        title: { style: { color: '#9fcbe3', fontWeight: '600', fontSize: '12px' } }
    },
    plotOptions: {
        series: { shadow: false, animation: { duration: 400 } },
        area: {
            fillOpacity: 0.22,
            lineWidth: 2,
            marker: { enabled: false }
        },
        line: { lineWidth: 2, marker: { enabled: false } },
        column: { borderWidth: 0, borderRadius: 3 }
    },
    tooltip: {
        backgroundColor: 'rgba(16, 21, 27, 0.82)',
        borderColor: 'rgba(46,166,236,0.45)',
        borderWidth: 1,
        borderRadius: 10,
        style: { color: '#eaf2f7' },
        shadow: false
    },
    legend: {
        backgroundColor: 'transparent',
        borderWidth: 0,
        itemStyle: { color: '#c3d2db', fontWeight: 'normal', fontSize: '12px' },
        itemHoverStyle: { color: '#fff' },
        itemHiddenStyle: { color: '#566069' }
    },
    navigator: { margin: 10 },
    labels: { style: { color: '#9fb3bf' } },
    credits: { style: { color: '#4a5660' } }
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
LOGO_DST=$(locate_file padavan-ng/trunk/user/www/n56u_ribbon_fixed/bootstrap/img/padavan_logo.png padavan_logo.png)

if [[ -f "$LOGO_SRC" && -n "${LOGO_DST:-}" && -f "$LOGO_DST" ]]; then
  cp "$LOGO_SRC" "$LOGO_DST"
  echo "replaced $LOGO_DST with redesigned wifi-in-V logo"
else
  echo "WARNING: $LOGO_SRC or upstream padavan_logo.png not found — skipping logo swap, check paths"
fi

# --- Help-badge engine (tap-to-pin for the CSS-only hover tooltips) ------
# The .help-badge/.help-detail CSS above already works with zero JS: any
# page using those classes gets a hover/focus reveal for free, because
# every admin page already loads main.css. This script only upgrades that
# to tap-to-pin for touch screens (which have no hover). It's dropped
# next to highcharts_theme.js so it's ready to use, but — unlike the CSS,
# which applies the moment a page uses the class names — a page must add
# one <script src=".../help_engine.js"> tag to actually load it. Finding
# and editing the individual .asp page templates to add that tag (and to
# add the help-badge/help-detail markup with real explanations for each
# field) is a separate, larger job: see the project notes for status.
HELP_JS_SRC="assets/help_engine.js"
BOOTSTRAP_JS_DIR=$(find padavan-ng/trunk/user/www -type d -path '*/bootstrap/js' 2>/dev/null | head -n1)
HELP_JS_DST=""
if [[ -n "$BOOTSTRAP_JS_DIR" ]]; then
  HELP_JS_DST="$BOOTSTRAP_JS_DIR/help_engine.js"
fi
if [[ -f "$HELP_JS_SRC" && -n "$HELP_JS_DST" ]]; then
  cp "$HELP_JS_SRC" "$HELP_JS_DST"
  echo "placed $HELP_JS_DST (not yet referenced by any page — see notes)"
else
  echo "WARNING: $HELP_JS_SRC missing or no bootstrap/js dir found — skipping help engine"
fi

# --- Live CPU/RAM sparklines (real telemetry, not mockup sample data) ----
# state.js already builds the top "system info" banner (#cpu_info /
# #mem_info) and already polls /system_status_data.asp every 2s via the
# firmware's own json_system_status() C hook (user/httpd/web_ex.c) — that
# backend and polling loop are unmodified upstream behavior, already
# running on every admin page today. This step only (a) wraps the two
# existing status spans with an inline SVG sparkline placeholder in
# show_banner()'s generated markup, and (b) extends showSystemInfo() to
# keep a small rolling history per poll and redraw those paths — so the
# line is real measured CPU-busy% / RAM-used% history, not illustrative
# data. CSS for it is appended to main.css separately below (own marker,
# independent of the dark-mode-override block, so it still lands even on
# a rebuild where that block is already present and skipped).
STATE_JS=$(locate_file padavan-ng/trunk/user/www/n56u_ribbon_fixed/state.js state.js)

if [[ -n "${STATE_JS:-}" && -f "$STATE_JS" ]]; then
  python3 - "$STATE_JS" <<'PY'
import sys
path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    lines = f.readlines()

if any("__sparkCpuHist" in l for l in lines):
    print("live sparkline patch already present in state.js — skipping")
    sys.exit(0)

def find(sub):
    for i, l in enumerate(lines):
        if sub in l:
            return i
    return -1

i_cpu = find('id="cpu_info"')
i_mem = find('id="mem_info"')
i_decl = find("function setSystemInfo(response){")
i_memhtml = find('$j("#mem_info").html(')

if -1 in (i_cpu, i_mem, i_decl, i_memhtml):
    print("WARNING: sparkline anchors not found in state.js — skipping, check upstream source layout changed")
    sys.exit(0)

lines[i_cpu] = (
    '\tbc += \'    <td><span class="spark-wrap"><svg class="spark-bg" viewBox="0 0 120 48" '
    'preserveAspectRatio="none"><path id="cpu_spark_path" class="spark-line spark-line-cpu" '
    'fill="none" d=""></path></svg><span id="cpu_info"> -- % </span></span></td>\\n\';\n'
)
lines[i_mem] = (
    '\tbc += \'    <td><span class="spark-wrap"><svg class="spark-bg" viewBox="0 0 120 48" '
    'preserveAspectRatio="none"><path id="mem_spark_path" class="spark-line spark-line-mem" '
    'fill="none" d=""></path></svg><span id="mem_info"> -- MB / -- MB </span></span></td>\\n\';\n'
)

decl_block = (
    "var __sparkCpuHist = [];\n"
    "var __sparkMemHist = [];\n"
    "var __SPARK_MAX = 30;\n"
    "\n"
    "function __sparkPush(hist, value){\n"
    "\thist.push(value);\n"
    "\tif (hist.length > __SPARK_MAX)\n"
    "\t\thist.shift();\n"
    "}\n"
    "\n"
    "function __sparkPath(hist){\n"
    "\tif (hist.length < 2)\n"
    "\t\treturn '';\n"
    "\tvar w = 120, h = 44, pad = 2;\n"
    "\tvar step = w / (__SPARK_MAX - 1);\n"
    "\tvar offset = __SPARK_MAX - hist.length;\n"
    "\tvar d = '';\n"
    "\tfor (var i = 0; i < hist.length; i++){\n"
    "\t\tvar x = (offset + i) * step;\n"
    "\t\tvar v = Math.max(0, Math.min(100, hist[i]));\n"
    "\t\tvar y = pad + (h - (v / 100 * h));\n"
    "\t\td += (i === 0 ? 'M' : 'L') + x.toFixed(1) + ',' + y.toFixed(1);\n"
    "\t}\n"
    "\treturn d;\n"
    "}\n"
    "\n"
)
lines[i_decl] = decl_block + lines[i_decl]

lines[i_memhtml] = (
    lines[i_memhtml]
    + "\n"
    + "\tvar __memUsedPct = sysinfo.ram.total ? (sysinfo.ram.used * 100 / sysinfo.ram.total) : 0;\n"
    + "\t__sparkPush(__sparkCpuHist, cpu_now.busy);\n"
    + "\t__sparkPush(__sparkMemHist, __memUsedPct);\n"
    + '\tif ($("cpu_spark_path"))\n'
    + '\t\t$("cpu_spark_path").setAttribute("d", __sparkPath(__sparkCpuHist));\n'
    + '\tif ($("mem_spark_path"))\n'
    + '\t\t$("mem_spark_path").setAttribute("d", __sparkPath(__sparkMemHist));\n'
)

with open(path, "w", encoding="utf-8") as f:
    f.writelines(lines)
print("patched " + path + " with live CPU/RAM sparkline history + redraw")
PY
else
  echo "WARNING: state.js not found under padavan-ng/trunk/user/www — skipping live sparklines, check upstream source layout changed"
fi

if [[ -n "${MAIN_CSS:-}" && -f "$MAIN_CSS" ]]; then
  if grep -q "main-info-spark" "$MAIN_CSS"; then
    echo "sparkline CSS already present in $MAIN_CSS — skipping"
  else
    cat >> "$MAIN_CSS" <<'CSS'

/* === main-info-spark: live CPU/RAM sparkline behind the existing
   #cpu_info / #mem_info banner text (see state.js patch). Thin, faded
   at both ends so it reads as a quiet backdrop, not a competing shape —
   no fill, matches the liquid-glass accent colors above. === */
.spark-wrap { position: relative; display: inline-block; padding: 2px 0; }
.spark-wrap .spark-bg {
  position: absolute; left: -4px; top: 50%; transform: translateY(-50%);
  width: 124px; height: 44px; pointer-events: none; z-index: 0;
  -webkit-mask-image: linear-gradient(90deg, transparent 0%, #000 18%, #000 82%, transparent 100%);
  mask-image: linear-gradient(90deg, transparent 0%, #000 18%, #000 82%, transparent 100%);
}
.spark-wrap > span { position: relative; z-index: 1; }
.spark-line { stroke-width: 1.1; stroke-linejoin: round; stroke-linecap: round; }
.spark-line-cpu { stroke: rgba(46,166,236,.4); }
.spark-line-mem { stroke: rgba(47,209,157,.4); }
/* === end main-info-spark === */
CSS
    echo "appended live-sparkline CSS to $MAIN_CSS"
  fi
else
  echo "WARNING: main.css not found under padavan-ng/trunk/user/www — skipping sparkline CSS, check upstream source layout changed"
fi
