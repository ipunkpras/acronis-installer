#!/bin/bash
# Acronis Cyber Protect Agent Installer   •   dcloud.co.id

# This block must stay first. Plain su keeps the exported functions and the PATH
# of the user: a function named like a command, even like a builtin (readonly,
# unset), would run as root instead of it. An assignment cannot be replaced, and
# in posix mode bash looks for unset and set before it looks for functions. From
# there on builtin is the real one and removes all the others.
POSIXLY_CORRECT=1
unset -f builtin
builtin set +o posix
builtin unset POSIXLY_CORRECT
while IFS= builtin read -r _v; do builtin unset -f -- "$_v"; done < <(builtin compgen -A function)
# Plain su also keeps shell options that the user exported in SHELLOPTS and
# BASHOPTS: allexport hands the token to every program, xtrace prints it, others
# (errexit, noglob, nocasematch, xpg_echo, ...) change what the script does. Back
# to the defaults: these two lists hold what bash 4.2 to 5.3 turns on itself.
set +abefkmptuvxCEHPT +o history +o ignoreeof -hB
# Posix mode turned inherit_errexit on. bash 4.2 does not know it, and even a hidden
# error message makes bash open a translation file at a path taken from LANGUAGE.
for _v in $(compgen -A shopt inherit_errexit) ${BASHOPTS//:/ }; do
  case $_v in
    login_shell|restricted_shell) ;;   # cannot be changed
    checkwinsize|cmdhist|complete_fullquote|extquote|force_fignore|globasciiranges|globskipdots|\
    hostcomplete|interactive_comments|patsub_replacement|progcomp|promptvars|sourcepath) ;;
    *) shopt -u "$_v" 2>/dev/null;;
  esac
done
# With the umask 0 of a user everyone could change the logs. For group and others
# this only takes rights away: a stricter one (027, 077) stays, also for the
# Acronis installer. The owner, root, keeps all rights: the tool needs them.
umask u=rwx,go-w
# The only PATH of this tool and of all it starts; exported below.
SYS_PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PATH=$SYS_PATH

readonly VERSION="3.4.0"   # Semantic Versioning: MAJOR.MINOR.PATCH
# 3.4.0 — NEW menu item "l Collect service logs": Acronis service logs of
#   a time range (24 h / 3 days / 7 days / all) from the KB 60371 log
#   folders, systemd status + journal of the 4 services, snapapi kernel
#   messages, OS / disk / memory / time-sync / portal context and the
#   tool logs, packed into service_logs_<host>_<ts>.tar.gz with SUMMARY.txt
#   (200 MB cap, files > 50 MB keep their tail, token never included).
#   On-screen Findings: stopped services, snapapi missing, portal
#   unreachable, /var low on space, clock not synced, ERROR/FATAL lines per
#   log. Transfer outputs now includes these bundles. Empty-array
#   expansions in the 3.2.1 / 3.4.0 code guarded for bash 4.2 (set -u).
# 3.3.0 — NEW menu item "g Re-register agent": register the installed agent
#   again with a new token (other tenant / portal, offline or deleted
#   machine) WITHOUT reinstalling. Follows the official Acronis docs
#   (Registering workloads by using a registration token / Unregistering
#   workloads, command line; KB 67492): RegisterAgent -o unregister, then
#   -o register -t cloud -a <data center address> --token <token>. Token
#   format checked (XXXX-XXXX-XXXX), address must be https://host, one
#   Yes/No confirm, Verification + final verdict, token never in the logs.
#   Help: new page "Re-register agent"; "Which feature?" moved to key w.
# 3.2.1 — Clean artifacts: preview + confirm. Before it deleted at once,
#   incl. the installer .bin the user chose to KEEP (breaking the local-
#   installer reuse), removed installer-tmp/ + cvt_tool/ without listing
#   or counting them, and left a token options-file from an interrupted
#   install and acropsh_x_* folders behind. Now: list with sizes, "Delete
#   leftovers?" (default Yes), "Delete installer .bin too?" (default No),
#   leftover token files always shredded, "N item(s) removed, X freed".
# 3.2.0 — Help rewritten for readability: a one-screen topic picker
#   (same shortcut letters as the menu) instead of a 62-line wall of text;
#   one short page per feature with the same layout every time (What it
#   does / When to use it / You need / Steps / Result & files / Tips) in
#   plain words; new pages "Which feature should I use?" (situation ->
#   feature), "Keys & settings" and "Files & contact"; lines fit 80 columns.
# 3.1.3 — FIX Backup traffic debug always said "NO agent-to-cloud
#   connection found" even while a backup was uploading: `ss` ran without
#   -n, so ports showed as names (":https") and the ":443" grep never
#   matched. New agent_conns(): numeric ss, counts only connections of
#   Acronis processes to Acronis ports (443/8443/44445/55556/7770-7800),
#   any connection to the cloud-storage ports 44445/55556, or to the portal
#   IPs — unrelated HTTPS (kubelet, apt, ...) no longer counts. Snapshot
#   lists peer + process, live lines show "agent conns N", idle = TX below
#   5 KB/s (a busy NIC is never exactly 0), and a heavy upload with no
#   attributable connection now gives a warning instead of a hard error.
# 3.1.2 — every feature now ends with ONE clear final verdict (since 3.0.0
#   several flows just stopped after the spinner's ◇ line):
#   - Uninstall: Verification block (acronis_mms stopped? files removed?)
#     + "Uninstall completed" / "traces remain" / "Uninstall FAILED"
#   - Install / Reinstall: Verification (exit code, acronis_mms, version)
#     + "Install completed — agent vX is running" / "Reinstall completed"
#     / "finished, but acronis_mms not active" / "Install FAILED"
#   - Check components: summary verdict (version, registered agents,
#     feature dirs, snapapi) — warns when snapapi is not loaded
#   - CVT: single verdict (2FA case printed two successes), timeout (124)
#     reported as such
#   - acropsh: only a report created by THIS run counts (ls -t picked up
#     older reports); warns when no new report was produced
#   - Clean artifacts: "nothing to clean" instead of "cleaned (0 file(s))"
#   - cli/manual mode: closing "└ Failed. exit N" line on failure too
# 3.1.1 — FIX: spinner line doubled ("Uninstalling agent ... 0sDone" + a
#   second spinner line) when the command printed while the spinner redrew
#   its line. run_bg now captures stdout/stderr in a temp file and shows the
#   last 10 lines only on failure. Reinstall step counter fixed (was 7/9 ->
#   8/10; the remove step is now counted from the start).
# 3.1.0 — Uninstall agent: ONE Yes/No confirmation, always a full purge
#   (two-step "type UNINSTALL" + keep-config question removed).
#   NEW Reinstall agent (menu e): Yes/No, then the new installer is
#   prepared first (local or download, token optional), then uninstall
#   --no-purge (config, logs & registration kept) and install again —
#   cancelling before the removal leaves the current agent untouched.
#   Install agent: new first step "Installer source" — reuse an agent .bin
#   already on the machine (~/acronis-installer, current dir, /tmp; newest
#   first, arch-checked) or download from the portal; no local file =
#   straight to download. cli: ACRONIS_BIN=/path/file.bin skips download
#   (a local ACRONIS_BIN is never deleted). Install split into
#   install_prepare + install_run; steps auto-numbered.
# 3.0.0 — UI REDESIGN in the style of modern CLI tools (Vite / Astro /
#   Clack prompts): ┌ │ └ guide rail, ◆ active / ◇ answered prompt states,
#   arrow-key select menus (↑↓ j/k Home/End PgUp/PgDn, shortcut letters,
#   Esc = cancel), y/n toggle confirms, masked password input, ◒◐◓◑
#   spinner that ends in a ◇ done / ■ failed result line, █░ download bar,
#   Vite-style status block with "ready in N ms". ACRONIS_ASCII=1 = pure
#   ASCII symbols; NO_COLOR or non-TTY output = no colours (clean CI logs).
#   FIXES found in review:
#   - root check now runs BEFORE out_dir/audit write anything
#   - set -u crashed on unset ACRONIS_RAIN / ACRONIS_TOKEN / USER
#   - `umask 077` for the token file leaked into the whole session: every
#     later log/report became 600 — unreadable over SFTP (restored now)
#   - registration token was echoed on screen while typing (now masked)
#   - menu item [10] was unreachable (read -n1 took "1" = Install)
#   - token options-file stayed on disk after Ctrl-C (EXIT trap shreds it)
#   - acropsh: TMPDIR export leaked to the session; manually provided
#     acropsh.zip was deleted after every run; `file` binary required
#     (absent on minimal images) — now `unzip -tq`; python3 pre-check
#   - sysinfo: a failed run reported an OLD report as freshly collected
#   - transfer: default "~/acronis-collected" was tilde-expanded LOCALLY;
#     key-auth path skipped the mkdir pre-check and could block on a
#     hidden password prompt (BatchMode=yes now); /tmp fallback was 777
#     (world-readable logs) — now per-user dir, mode 700
#   - install heartbeat delayed the result by up to 30s after exit
#   - "WIB" clock printed the server's TZ (now TZ=Asia/Jakarta)
#   - "delete installer" removed every CyberProtect*.bin, not just ours
#   - Help page lacked Collect SysInfo / Traffic Debug / Transfer Outputs
# 2.9.18 — FIX: acropsh service_summary reports (mkstemp names like
#   tmpXXXX-service_summary.html) were never picked up by Transfer Outputs
#   (pattern only had acropsh_*.log/zip). Now included; legacy reports in
#   /tmp (v2.5.3-) are copied into the output dir first so they ship too.
# 2.9.17 — NO-DEP+FIX: dropped sshpass entirely. Password auth now uses
#   OpenSSH's NATIVE SSH_ASKPASS mechanism (helper script + env var in a
#   subshell + setsid): zero new packages, zero restarts, no argv leak.
#   Destination pre-check via ssh: mkdir -p + test -w; not writable (e.g.
#   restricted user writing to /root) → automatic fallback /tmp/acronis-collected.
#   Both exit paths (pw / key auth) report success or failure consistently.
# 2.9.16 — FIX+SEC: Transfer Outputs never prompted for a password (scp ran
#   detached via run_bg, stdin not connected — hung/fail silently). Now:
#   hidden prompt (read -rs — not in shell history), password passed via
#   SSHPASS env var in a subshell (sshpass -e): never in argv, never in ps aux.
#   Empty input = key auth path. Auto-installs sshpass if missing.
# 2.9.15 — NEW: Transfer Outputs (menu [T] / shortcut t): ship all tool
#   outputs (cvt/acropsh logs+zip, sysinfo system_report_*, audit log) to
#   another host via SCP as one tarball. Acronis installer .bin NEVER sent.
# 2.9.14 — FIX: spinner was invisible — outer ">/dev/null 2>&1" on run_bg
#   silences the whole function including the spinner. Output redirect moved
#   INSIDE (bash -c wrapper) — spinner prints, binary stays quiet.
# 2.9.13 — Collect SysInfo: spinner + live elapsed counter while the report
#   collects (run_bg). Was fully silent for minutes — indistinguishable from
#   a hang on log-heavy machines.
# 2.9.12 — NEW: Collect System Information (menu [9] / shortcut r): official
#   Acronis system report per KB — systeminfo binary (agent >= 11.8.177,
#   report from /var/lib/Acronis/sysinfo/) with acrocmd sysinfo --loc=
#   fallback for older agents. Report copied to ~/acronis-installer/.
# 2.9.11 — CRITICAL: restored gui/cli installer launch line deleted by the
#   2.9.2 manual-mode refactor. Since 2.9.2 the .bin never executed in gui/cli
#   mode: pid=$! grabbed the finished download pid, wait returned stale exit 0,
#   and the script reported "Installation completed" falsely. All gui/cli
#   installs since 2.9.2 (six releases) were no-ops.
# 2.9.10 — Check Components output compacted to fit one screen on short
#   terminals: feature dirs now ONE line (was 7), section separator dropped.
#   Symptom fixed: snapapi status + "Press any key" prompt scrolled off-screen.
# 2.9.9 — header polish + host info: updated-date/clock moved INSIDE the box
#   as a third centered line, pure ASCII (the old line below the box was
#   left-anchored and ran past the box edge); box width shrink-wraps to the
#   widest line (fixed 44 cols left a ragged right side); new status line
#   above Agent: hostname + primary-NIC IP (default-route source address)
# 2.9.8 — header truly symmetric on ALL terminals: emoji removed from the
#   box (its column width is font-dependent — the source of the ragged edge);
#   shield emoji now lives in the one-shot splash, box interior is pure ASCII
# 2.9.7 — header box symmetric (centered lines); blank line before agent
#   status; new portal connectivity status line (TCP probe :443, 3s timeout)
# 2.9.6 — no-flicker clock: menu painted once, clock line repainted in-place
#   every 30s via cursor moves (was 1s full clear+redraw = terminal glitch);
#   one-shot intro splash (shield arming pulse)
# 2.9.5 — all user-facing output English; menu items aligned with short
#   one-line descriptions (dim); Indonesian contact block translated
# 2.9.4 — menu polish: header last-updated month/year + live WIB clock
#   (1s redraw loop, keypress stops), Help/Exit separated into own misc
#   column, Help page gets contact emails
# 2.9.3 — cleanup fix: delete only the .bin + installer-tmp, not the whole
#   ~/acronis-installer folder — rm -rf $TMP removed the install LOG and
#   audit.log that tee was still writing to ("No such file or directory"
#   after "Installer deleted"), and wiped the audit trail every install
# 2.9.2 — manual mode fix: run .bin directly on the controlling tty instead
#   of piping through tee — Acronis' TUI wizard renders degenerate (tiny
#   dialog in top-left corner) when stdout/stderr is a pipe, not a terminal
# 2.9.1 — third mode "manual": guided portal/version/token/download flow
#   then runs the .bin WITHOUT -a — Acronis' own interactive setup wizard
#   (component checklist, F12 descriptions) drives the install
# 2.9.0 — dual mode: gui (interactive menu, default) + cli (automation:
#   ACRONIS_MODE=cli + ACRONIS_TOKEN/PORTAL/VERSION/COMPONENT/DEBUG/KEEP_BIN
#   env vars, zero prompts, proper exit codes, pause suppressed)
# 2.8.0 — multi-portal: portal picker (preset Datacomm + custom URL),
#   optional -C/--rain registration-server override (in options-file,
#   hidden from ps), version scan + installer download from chosen portal
# 2.7.0 — loading UX + components: real progress bar on downloads
#   (% [####----] got/total), ASCII spinner (braille broke on many fonts)
#   with elapsed time, mm:ss install heartbeat, [8] Check Components (v):
#   agent version, registered agents, feature dirs, snapapi module state
# 2.6.0 — install hardening (P1-P3): token in options-file (600, shredded
#   after — invisible in ps), component selection via --components-list/-i,
#   --tmp-dir into ~/acronis-installer, optional -d debug
# 2.5.3 — acropsh: TMPDIR=OUT_DIR (reports born in ~/acronis-installer, no
#   post-run mv); cleanup message reflects both paths
# 2.5.2 — help page fix: color vars now ANSI-C quoted ($'\033[..]m') so
#   heredoc renders colors instead of literal escape codes
# 2.5.1 — all outputs now go to ~/acronis-installer/ (real user's home):
#   CVT log, acropsh zip/report, install log+bin, audit copy. /var/log kept
# 2.5.0 — menu: "Cleanup Tmp" renamed "Clean Artifacts" (k), added Help (h)
#   page explaining every menu function; cleanup also removes kept .bin installers
# 2.4.3 — install: auto-select installer matching OS architecture
#   (x86_64/x86/arm64 via uname -m); manual keyword fallback kept
# 2.4.2 — menu footer shows the RUNNING Acronis agent version
#   (installer.version / package / aakore CLI fallbacks) instead of tool info only
# 2.4.1 — kmod note: informational message when acronis_kmod_service is
#   inactive (oneshot DKMS builder — normal after module is built)
# 2.4.0 — UX + audit layer:
#  - audit(): every action (start/result/exit code) appended to
#    /var/log/acronis-tools-<hostname>.log — one persistent audit trail
#  - uninstall: TWO-STEP confirm (y/N then type UNINSTALL) + service summary
#    table shown BEFORE anything is removed
#  - numbered step() progress labels in install flow
#  - menu: aligned status line showing acronis_mms live state
#  - svc_table(): colored service summary reused by check + uninstall
# 2.3.1 — changes (on top of 2.0.0 fixes):
#  - acropsh: HTML report chmod 644 after run (tempfile creates it root:600,
#    unreadable via SFTP without root) + path printed after run
# 2.3.0 — changes (on top of 2.0.0 fixes):
#  - acropsh: fix 401 download — two-step SharePoint fetch (visit page for
#    session cookie, then download with it). Manual /tmp/acropsh.zip fallback kept.
# 2.2.1 — changes (on top of 2.0.0 fixes):
#  - CVT: password now read hidden by bash (read -s) and piped to CVT
#    stdin — packed binary re-enables echo itself, stty -echo was not enough
# 2.2.0 — changes (on top of 2.0.0 fixes):
#  - CVT: password prompt no longer echoes to terminal/history
#  - all user-facing messages now English
#  - exit code ASLI di-capture via wait (spinner v2.0 selalu return 0 →
#    fake "Installation completed" even when installer failed)
#  - download divalidasi: exit code + ukuran file vs Content-Length,
#    progress bar nyata (bukan spinner diam), atomic (.tmp → move)
#  - install: live output + heartbeat every 30s (no more "dark stuck" feel),
#    DEBIAN_FRONTEND=noninteractive + NEEDRESTART_MODE=a (skip prompt
#    needrestart yang bikin fase APT kelihatan menggantung)
#  - uninstall: cek exit code + verifikasi service mati + cek path dulu
#  - acropsh: link SharePoint bisa 401 → deteksi + fallback /tmp/acropsh.zip
#  - cleanup: find dengan kurung (precedence) + pattern sempit,
#    TIDAK lagi hapus semua *.zip di /tmp
#  - check_and_install_unzip: tanpa sudo (script sudah root), apt-get -qq
#  - set -e removed: menu survives a failed action
#  - post-install: verify acronis_mms active
#  - dead code progress_bar dihapus


set -uo pipefail
# With sudo -E and plain su, bash itself acts on these variables of the user, as
# root. They go first: on EL, an export or export -n of HISTFILESIZE makes bash
# cut the file that HISTFILE names, and one of EXECIGNORE or GLOBSORT turns it on.
# TMOUT ends every read, FUNCNEST stops functions, BASH_COMPAT changes [[ =~ ]].
# PIPESTATUS from the environment stays as it is and hides the real exit codes;
# (( )) and -eq then run a command that is in it.
# unset is safe for all of them. The Acronis installer does not get them back.
unset HISTFILE HISTFILESIZE HISTSIZE HISTCONTROL HISTIGNORE HISTTIMEFORMAT \
  TMOUT FUNCNEST BASH_COMPAT EXECIGNORE GLOBSORT PIPESTATUS
export PATH   # not earlier: see the export of HISTFILESIZE above
# The token stays a variable of this script, but no program started from here
# inherits it: some run as the invoking user, who can read /proc/<pid>/environ.
export -n ACRONIS_TOKEN I_TOKEN I_SECRET PASSWORD
# sudo -E and plain su also keep variables of the user that make programs run
# or load the user's files, and all of them run as root here. The known ones are
# removed for good. That list can miss a name, so of the rest the programs that
# this tool starts only inherit the few allowed here. Only the Acronis installer
# (and the env that starts it) gets the others back, see _private_exec: what it
# needs is not known.
VENDOR_ENV=()
# A proxy variable may only hold the address of a proxy. libproxy, which zypper
# uses, also takes pac+file:... or wpad: from it, and then loads a script and
# runs it as root. The value is not printed: it can hold a password.
_re='^((https?|socks(4a?|5h?)?)://.+|([^/@[:space:]]+@)?(\[[0-9a-f:.%]+\]|[^][/@:[:space:]]+)(:[0-9]+)?/?)$'
for _v in $(compgen -e); do
  [[ ${_v,,} == *_proxy && ${_v,,} != no_proxy ]] || continue
  _p=${!_v}; _p=${_p,,}
  [[ -z $_p ]] && continue
  if [[ $_p =~ (^|[[:space:],\;])(pac\+|wpad:) || ! $_p =~ $_re ]]; then
    unset "$_v"
    echo "Ignored $_v: only the address of an http, https or socks proxy is used" >&2
  fi
done
unset _re _p
for _v in $(compgen -e); do
  case $_v in
    LD_*|BASH_ENV|BASH_XTRACEFD|BASH_LOADABLES_PATH|ENV|CDPATH|GLOBIGNORE|POSIXLY_CORRECT|\
    GCONV_PATH|LOCPATH|NLSPATH|GETCONF_DIR|GLIBC_*|MALLOC_*|TERMINFO*|TERMCAP|\
    HOSTALIASES|LOCALDOMAIN|RES_OPTIONS|RESOLV_*|\
    APT_*|DPKG_*|DEBCONF_*|RPM_*|DNF*|LIBDNF*|LIBREPO_*|LIBSOLV_*|SOLV_*|YUM*|ZYPP*|\
    PYTHON*|PERL*|AWK*|GAWK*|GREP_*|PS_*|LIBPROC*|PROC_*|MODPROBE_*|\
    TAR_*|TAPE|GZIP*|BZIP*|XZ_*|ZSTD_*|UNZIP*|ZIP*|\
    BROWSER|PAGER|MANPAGER|EDITOR|VISUAL|LESS*|SYSTEMD_*|DBUS_*|XDG_*|\
    OPENSSL_*|SSL*|GNUTLS_*|NSS_*|P11_KIT_*|CURL_*|WGET*|SYSTEM_WGETRC|NETRC|\
    GNUPG*|GPG_*|SSH_ASKPASS*|SSH_SK_*|KRB5_*|GSS_*|\
    MAKE*|GNUMAKEFLAGS|MFLAGS|CROSS_COMPILE|KBUILD_*|GCC_*|COMPILER_PATH) unset "$_v";;
    PATH|HOME|TERM|LANG|LC_*|_|\
    http_proxy|https_proxy|HTTPS_PROXY|all_proxy|ALL_PROXY|no_proxy|NO_PROXY|HTTP_PROXY) ;;
    TZ) export -n TZ;;   # back for the vendor in _private_exec
    EUID|UID|SHELLOPTS|BASHOPTS) export -n "${_v?}";;   # readonly, so unset fails; bash keeps the user's text in them
    *) export -n "${_v?}"; VENDOR_ENV+=("$_v");;
  esac
done
unset _v
export HOME=/root   # ~/.rpmmacros and ~/.debconfrc can run commands too

##############  COLOUR & THEME  ################
# 2.5.2: ANSI-C quoting -> real ESC chars at definition time.
RED=$'\033[31m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'
BLUE=$'\033[34m'; MAGENTA=$'\033[35m'; CYAN=$'\033[36m'
BOLD=$'\033[1m'; WHITE=$'\033[37m'; RESET=$'\033[0m'; DIM=$'\033[2m'
GRAY=$'\033[90m'; INV=$'\033[46;30m'   # 3.0.0: cyan badge (intro title)
# 3.0.0: https://no-color.org + plain output when stdout is not a terminal
if [[ -n ${NO_COLOR:-} || ! -t 1 ]]; then
  RED='' GREEN='' YELLOW='' BLUE='' MAGENTA='' CYAN='' BOLD='' WHITE=''
  RESET='' DIM='' GRAY='' INV=''
fi

# 2.8.0: multi-portal registry — "name|download_base|rain_url"
# rain_url empty = trust the .bin's injected registration server
PORTALS=(
  "Datacomm (cloudbackup.datacomm.co.id)|https://cloudbackup.datacomm.co.id/download/u/baas/4.0|"
)
# 3.0.0: host of the preset portal — used by the status probe, CVT, traffic debug
PORTAL_HOST=$(sed -E 's#^[^|]*\|https?://([^/|]+).*#\1#' <<<"${PORTALS[0]}")

# 2.9.0: MODE — "gui" (default interactive menu), "manual" or "cli" (automation).
MODE=${ACRONIS_MODE:-gui}
[[ $MODE != cli && $MODE != gui && $MODE != manual ]] && MODE=gui

UPDATED="Dec 2026"   # 2.9.4: month/year of the last tool update

##############  PRE-CHECK  ####################
# 3.0.0: moved up — previously out_dir + audit ran first and spat mkdir /
# permission errors at non-root users before this message appeared.
# Not $EUID: bash takes it from the environment, and -ne would run a command in it.
[[ $(PATH=$SYS_PATH id -u) == 0 ]] || { echo "Please run as root:  sudo $0"; exit 1; }
# bash does not take over a function whose name or text it rejects, for example
# apt-get in posix mode. It cannot remove it either, and a bash started from here
# would take it over. No normal system has one, so stop.
while IFS= read -r -d '' _v; do
  [[ $_v == BASH_FUNC_*'=() {'* ]] || continue
  echo "Not started: your environment holds a shell function that cannot be removed: $(printf '%q' "${_v%%=*}")"
  echo "Start the tool with sudo, or with su - instead of su."
  exit 1
done < <(env -0)
unset _v

##############  UI KIT (clack-style)  ##########
# 3.0.0: one small prompt library — every screen of the tool is drawn with
# these primitives so the look stays consistent:
#   ┌  intro            ◆  active prompt      ●  info
#   │  guide rail       ◇  answered / done    ▲  warning
#   └  outro / footer   ■  cancelled / error
UI_TTY=0; [[ -t 0 && -t 1 ]] && UI_TTY=1
if [[ ${ACRONIS_ASCII:-0} == 1 ]]; then
  S_BAR='|' S_START='+' S_END='+' S_ACTIVE='*' S_DONE='o' S_CANCEL='x'
  S_WARN='!' S_ERR='x' S_INFO='i' S_OK='+' S_ON='>' S_OFF=' ' S_ARROW='>'
  S_CHECK='v' S_CROSS='x' S_FULL='#' S_EMPTY='-' S_DOT='-' S_ELL='~'
  S_MASK='*' S_SEP='-'
  S_SPIN=('-' '\' '|' '/')
else
  S_BAR='│' S_START='┌' S_END='└' S_ACTIVE='◆' S_DONE='◇' S_CANCEL='■'
  S_WARN='▲' S_ERR='■' S_INFO='●' S_OK='◆' S_ON='●' S_OFF='○' S_ARROW='➜'
  S_CHECK='✓' S_CROSS='✗' S_FULL='█' S_EMPTY='░' S_DOT='·' S_ELL='…'
  S_MASK='•' S_SEP='─'
  S_SPIN=('◒' '◐' '◓' '◑')
fi

_ui_size() { local s; s=$( { stty size </dev/tty; } 2>/dev/null ) || s="24 80"; echo "$s"; }
_ui_cols() { local s; s=$(_ui_size); s=${s#* }; [[ $s =~ ^[0-9]+$ && $s -gt 20 ]] && echo "$s" || echo 80; }
_ui_rows() { local s; s=$(_ui_size); s=${s% *}; [[ $s =~ ^[0-9]+$ && $s -gt 5 ]] && echo "$s" || echo 24; }
# number of terminal rows a plain-text line of length $1 occupies
_ui_nlines() { local len=$1 cols=$2; (( len < 1 )) && len=1; echo $(( (len - 1) / cols + 1 )); }

ui_cursor_hide() { (( UI_TTY )) && printf '\033[?25l'; return 0; }
ui_cursor_show() { (( UI_TTY )) && printf '\033[?25h'; return 0; }

ui_bar()  { printf '%s%s%s\n' "$GRAY" "$S_BAR" "$RESET"; }
ui_line() { printf '%s%s%s  %s\n' "$GRAY" "$S_BAR" "$RESET" "$*"; }
# pipe filter: prefix every line of a command's output with the guide rail
ui_pipe() {
  local l
  while IFS= read -r l || [[ -n $l ]]; do
    l=${l##*$'\r'}   # keep only the last frame of \r progress lines
    printf '%s%s%s  %s%s%s\n' "$GRAY" "$S_BAR" "$RESET" "$DIM" "$l" "$RESET"
  done
}
ui_intro() {   # title [subtitle]
  printf '\n%s%s%s  %s %s %s  %s\n' "$GRAY" "$S_START" "$RESET" "$INV$BOLD" "$1" "$RESET" "${2:+$DIM$2$RESET}"
}
ui_outro() { ui_bar; printf '%s%s%s  %s\n\n' "$GRAY" "$S_END" "$RESET" "$*"; }
ui_section() {   # done-style heading inside a flow
  ui_bar
  printf '%s%s%s  %s%s%s%s\n' "$GREEN" "$S_DONE" "$RESET" "$BOLD" "$1" "$RESET" "${2:+  $DIM$2$RESET}"
}
ui_note() {      # title line...
  local t=$1 l; shift
  ui_section "$t"
  for l in "$@"; do ui_line "$l"; done
}
# symbol + message; extra lines of a multi-line message hang on the rail
_ui_sym() {
  local color=$1 sym=$2 msg=$3 l first=1
  while IFS= read -r l; do
    if (( first )); then printf '%s%s%s  %s\n' "$color" "$sym" "$RESET" "$l"; first=0
    else printf '%s%s%s  %s\n' "$GRAY" "$S_BAR" "$RESET" "$l"; fi
  done <<< "$msg"
}

# ---- select ------------------------------------------------------------
# ui_select OUTVAR "message" DEFAULT_INDEX "key|label|hint" ...
#   key  = optional one-letter shortcut (selects immediately)
#   sets OUTVAR to the chosen index; returns 1 on Esc, Ctrl-D, or q if no item has that
#   shortcut (cancelled), 2 when the
#   input has ended: a menu that is shown again must then stop, not loop. The same
#   after ten wrong answers from a pipe: "yes |" would send them forever
#
# Keys are read with -d '': Enter is then $'\n', and an empty key is a NUL. That is
# what a Ctrl-D becomes that was typed just before a prompt reads its first key
# (the terminal is still in line mode then). Without it, bash 4.2 (CentOS 7) takes
# the NUL for Enter, that is for a Yes. Ctrl-D always cancels, like Esc.
_ui_opt() {   # idx cur key label hint cols labelwidth
  local _i=$1 _c=$2 _k=$3 _l=$4 _h=$5 _cols=$6 _lw=${7:-0} _room
  _room=$(( _cols - 8 - (${#_k} ? 2 : 0) ))
  (( ${#_l} > _room )) && _l="${_l:0:_room-1}$S_ELL"
  _room=$(( _room - ${#_l} - 2 ))
  if (( _room < 4 )); then _h=''; elif (( ${#_h} > _room )); then _h="${_h:0:_room-1}$S_ELL"; fi
  # pad the label so hints line up in one column (when it still fits)
  (( _lw > ${#_l} && ${#_h} + _lw - ${#_l} <= _room )) && printf -v _l '%-*s' "$_lw" "$_l"
  local _key=''
  [[ -n $_k ]] && _key="$YELLOW$_k$RESET "
  if (( _i == _c )); then
    printf '\r\033[K%s%s%s  %s%s%s %s%s%s%s  %s%s%s\n' "$CYAN" "$S_BAR" "$RESET" \
      "$GREEN" "$S_ON" "$RESET" "$_key" "$BOLD" "$_l" "$RESET" "$DIM" "$_h" "$RESET"
  else
    printf '\r\033[K%s%s%s  %s%s%s %s%s%s%s  %s%s%s\n' "$CYAN" "$S_BAR" "$RESET" \
      "$DIM" "$S_OFF" "$RESET" "$_key" "$DIM" "$_l" "$RESET" "$GRAY" "$_h" "$RESET"
  fi
}
_ui_collapse() {  # lines msg value state(done|cancel)
  printf '\033[%dA\r\033[J' "$1"
  if [[ $4 == cancel ]]; then
    printf '%s%s%s  %s\n' "$RED" "$S_CANCEL" "$RESET" "$2"
    ui_line "${DIM}cancelled${RESET}"
  else
    printf '%s%s%s  %s\n' "$GREEN" "$S_DONE" "$RESET" "$2"
    ui_line "$DIM$3$RESET"
  fi
}
ui_select() {
  local _var=$1 _msg=$2 _cur=${3:-0}; shift 3
  local -a _opts=("$@")
  local _n=${#_opts[@]} _i _k _l _h _key _rest _hit _num _bad=0
  (( _n == 0 )) && return 1
  (( _cur < 0 || _cur >= _n )) && _cur=0
  ui_bar
  if (( ! UI_TTY )); then   # plain numbered fallback (piped / no terminal)
    printf '%s  %s\n' "$S_ACTIVE" "$_msg"
    for _i in "${!_opts[@]}"; do
      IFS='|' read -r _k _l _h <<<"${_opts[$_i]}"
      ui_line "$((_i+1))) $_l${_h:+  - $_h}"
    done
    while :; do
      _ui_plain _num 0 "$S_BAR  number [$((_cur+1))]: " || { _i=$?; echo; ui_line "cancelled"; return "$_i"; }
      [[ -z $_num ]] && _num=$((_cur+1))
      if [[ $_num == [qQ] ]]; then   # as in the drawn menu: the item with that key, else cancel
        for _i in "${!_opts[@]}"; do [[ ${_opts[$_i]} == [qQ]'|'* ]] && _num=$((_i+1)); done
        [[ $_num == [qQ] ]] && { ui_line "cancelled"; return 1; }
      fi
      [[ $_num =~ ^[0-9]+$ ]] && (( _num >= 1 && _num <= _n )) && break
      [[ -t 0 ]] || (( ++_bad < 10 )) || { _need_keys; return 2; }
    done
    printf -v "$_var" '%s' "$((_num-1))"
    return 0
  fi
  local _cols _max _vis _top=0 _lines _drawn=0 _foot _lw=0
  _cols=$(_ui_cols)
  for _i in "${!_opts[@]}"; do
    IFS='|' read -r _k _l _h <<<"${_opts[$_i]}"
    (( ${#_l} > _lw )) && _lw=${#_l}
  done
  _max=$(( $(_ui_rows) - 6 )); (( _max > 12 )) && _max=12; (( _max < 3 )) && _max=3
  _vis=$(( _n < _max ? _n : _max ))
  _lines=$(( _vis + 2 ))
  ui_cursor_hide
  while :; do
    (( _cur < _top )) && _top=$_cur
    (( _cur >= _top + _vis )) && _top=$(( _cur - _vis + 1 ))
    (( _drawn )) && printf '\033[%dA' "$_lines"
    _drawn=1
    printf '\r\033[K%s%s%s  %s%s%s\n' "$CYAN" "$S_ACTIVE" "$RESET" "$BOLD" "$_msg" "$RESET"
    for (( _i = _top; _i < _top + _vis; _i++ )); do
      IFS='|' read -r _k _l _h <<<"${_opts[$_i]}"
      _ui_opt "$_i" "$_cur" "$_k" "$_l" "$_h" "$_cols" "$_lw"
    done
    _foot="up/down move ${S_DOT} enter select ${S_DOT} esc cancel"
    (( _n > _vis )) && _foot="$((_cur+1))/$_n ${S_DOT} $_foot"
    printf '\r\033[K%s%s%s  %s%s%s\n' "$CYAN" "$S_END" "$RESET" "$DIM" "$_foot" "$RESET"
    IFS= read -rsn1 -d '' _key || { _ui_collapse "$_lines" "$_msg" "" cancel; ui_cursor_show; return 2; }
    case $_key in
      $'\e')
        _rest=''; IFS= read -rsn2 -t 0.05 _rest || true
        case $_rest in
          '[A'|'OA') (( _cur = _cur > 0 ? _cur - 1 : _n - 1 ));;
          '[B'|'OB') (( _cur = _cur < _n - 1 ? _cur + 1 : 0 ));;
          '[H'|'OH') _cur=0;;
          '[F'|'OF') _cur=$(( _n - 1 ));;
          '[5') read -rsn1 -t 0.05 _ || true; (( _cur = _cur - _vis < 0 ? 0 : _cur - _vis ));;
          '[6') read -rsn1 -t 0.05 _ || true; (( _cur = _cur + _vis > _n - 1 ? _n - 1 : _cur + _vis ));;
          '') _ui_collapse "$_lines" "$_msg" "" cancel; ui_cursor_show; return 1;;
        esac;;
      $'\n'|' ') break;;
      ''|$'\x04') _ui_collapse "$_lines" "$_msg" "" cancel; ui_cursor_show; return 1;;
      *)
        _hit=-1
        for _i in "${!_opts[@]}"; do
          IFS='|' read -r _k _ _ <<<"${_opts[$_i]}"
          [[ -n $_k && ${_k,,} == "${_key,,}" ]] && { _hit=$_i; break; }
        done
        if (( _hit >= 0 )); then _cur=$_hit; break; fi
        case $_key in
          q|Q) _ui_collapse "$_lines" "$_msg" "" cancel; ui_cursor_show; return 1;;
          k) (( _cur = _cur > 0 ? _cur - 1 : _n - 1 ));;
          j) (( _cur = _cur < _n - 1 ? _cur + 1 : 0 ));;
        esac;;
    esac
  done
  IFS='|' read -r _k _l _h <<<"${_opts[$_cur]}"
  _ui_collapse "$_lines" "$_msg" "$_l" done
  ui_cursor_show
  printf -v "$_var" '%s' "$_cur"
}

# ---- text / password ----------------------------------------------------
# _ui_read OUTVAR secret(0|1)  one line from the terminal; 1 = Esc, 2 = Ctrl-D
#   or the terminal is gone
#   The line mode of the terminal would only hand Esc over together with Enter,
#   as a part of the text. So the keys are read one by one: Esc alone cancels at
#   once; arrow keys and paste marks (Esc [ ...) are skipped.
_ui_read() {
  local _out=$1 _hide=$2 _k _s='' _i _rc=0
  TTY_SAVE=$(stty -g 2>/dev/null)
  stty -icanon -echo min 1 time 0 2>/dev/null   # also between two keys: a pasted token must not show up
  while :; do
    IFS= read -rsn1 -d '' _k || { _rc=2; break; }
    case $_k in
      $'\n'|$'\r') break;;
      $'\e')
        _k=''; IFS= read -rsn1 -t 0.05 _k || true
        [[ $_k == '[' || $_k == O ]] || { _rc=1; break; }
        _i=0
        while (( _i++ < 32 )); do
          _k=''; IFS= read -rsn1 -t 0.05 _k || { _rc=1; break 2; }
          [[ $_k == [[:alpha:]~] ]] && break
        done;;
      $'\x7f'|$'\b')
        [[ -n $_s ]] || continue
        _s=${_s%?}; (( _hide )) || printf '\b \b';;
      $'\x15'|$'\x17')   # Ctrl-U: whole line, Ctrl-W: last word
        _i=${#_s}
        if [[ $_k == $'\x15' ]]; then _s=''
        else _s=${_s%"${_s##*[![:space:]]}"}; _s=${_s%"${_s##*[[:space:]]}"}; fi
        (( _hide )) || while (( _i-- > ${#_s} )); do printf '\b \b'; done;;
      ''|$'\x04') [[ -n $_s ]] || { _rc=2; break; };;
      [[:cntrl:]]) ;;
      *) _s+=$_k; (( _hide )) || printf '%s' "$_k";;
    esac
  done
  [[ -n $TTY_SAVE ]] && stty "$TTY_SAVE" 2>/dev/null
  TTY_SAVE=''
  echo
  printf -v "$_out" '%s' "$_s"
  return "$_rc"
}
# _ui_plain OUTVAR secret(0|1) "prompt"  one answer for the plain prompts: the
#   output is piped or there is no terminal. 1 = Esc, 2 = end of input. With
#   "| tee log" the keyboard is still a terminal, so Esc must cancel there too.
#   What is typed goes to stderr, like the prompt, not into the piped output.
_ui_plain() {
  local _pv='' _prc=0
  if [[ -t 0 ]]; then
    printf '%s' "$3" >&2
    _ui_read _pv "$2" >&2 || { _prc=$?; _pv=''; }
    # no spaces around it, as below; not with <<<, that can be a file on disk
    _pv=${_pv#"${_pv%%[![:space:]]*}"}; _pv=${_pv%"${_pv##*[![:space:]]}"}
  else
    read -r _pv || _prc=2    # the last line may have no line end: the caller decides
    (( $2 )) && echo
    [[ $_pv == *$'\e'* ]] && _pv='' _prc=1
  fi
  printf -v "$1" '%s' "$_pv"
  return "$_prc"
}

# ui_text OUTVAR "message" [default] [required 0|1] [hint] [secret 0|1]
#   returns 1 on Esc or end of input (Ctrl-D): the caller must cancel, not go on
ui_text() {
  local _var=$1 _msg=$2 _def=${3:-} _req=${4:-0} _ph=${5:-} _sec=${6:-0}
  local _val='' _typed='' _extra=0 _cols _up _shown
  ui_bar
  if (( ! UI_TTY )); then
    _ui_plain _typed "$_sec" "$_msg${_def:+ [$_def]}: " || { echo; ui_line "cancelled"; return 1; }
    _val=${_typed:-$_def}
    [[ $_req == 1 && -z $_val ]] && return 1
    printf -v "$_var" '%s' "$_val"
    return 0
  fi
  _cols=$(_ui_cols)
  while :; do
    printf '%s%s%s  %s%s%s%s\n' "$CYAN" "$S_ACTIVE" "$RESET" "$BOLD" "$_msg" "$RESET" "${_def:+ $DIM($_def)$RESET}"
    [[ -n $_ph ]] && printf '%s%s%s  %s%s%s\n' "$CYAN" "$S_BAR" "$RESET" "$DIM" "$_ph" "$RESET"
    printf '%s' "$CYAN$S_BAR$RESET  "
    _ui_read _typed "$_sec" || { ui_line "${DIM}cancelled${RESET}"; return 1; }
    _val=${_typed:-$_def}
    # rows to erase: header + hint + input line (wrap-aware) + old error lines
    _up=$(( $(_ui_nlines $(( 3 + ${#_msg} + (${#_def} ? ${#_def} + 3 : 0) )) "$_cols") \
          + (${#_ph} ? $(_ui_nlines $(( 3 + ${#_ph} )) "$_cols") : 0) \
          + $(_ui_nlines $(( 3 + (_sec ? 0 : ${#_typed}) )) "$_cols") + _extra ))
    printf '\033[%dA\r\033[J' "$_up"
    if [[ $_req == 1 && -z $_val ]]; then
      printf '%s%s%s  %s\n' "$YELLOW" "$S_WARN" "$RESET" "$_msg"
      ui_line "${YELLOW}a value is required${RESET}"
      _extra=2
      continue
    fi
    break
  done
  if (( _sec )); then
    if [[ -n $_val ]]; then
      printf -v _shown '%*s' "$(( ${#_val} > 16 ? 16 : ${#_val} ))" ''
      _shown=${_shown// /$S_MASK}
    else _shown='(empty)'; fi
  else
    _shown=${_val:-(empty)}
  fi
  printf '%s%s%s  %s\n' "$GREEN" "$S_DONE" "$RESET" "$_msg"
  ui_line "$DIM$_shown$RESET"
  printf -v "$_var" '%s' "$_val"
}
ui_password() { ui_text "$1" "$2" "" "${3:-0}" "${4:-}" 1; }

# ---- confirm -------------------------------------------------------------
# A Yes must be typed by somebody: not from a pipe ("yes |"), a file or cron.
# Depends on stdin only, the output may be piped (| tee). cli mode never asks.
NO_KEYS=0   # 1 = refused: the main menu stops, more input would come forever
_need_keys() {   # [action that cli mode cannot do]
  [[ -t 0 ]] && return 0
  (( NO_KEYS )) && return 1   # said once
  NO_KEYS=1
  error "Refused: this needs a terminal. A Yes from a pipe, a file or cron does not count"
  ui_line "Start the tool in a terminal: sudo bash ./installer-acronis.sh"
  if [[ -n ${1:-} ]]; then
    ui_line "$1 has no form without a terminal: ACRONIS_MODE=cli only installs."
  else
    ui_line "Only an install works without one: ACRONIS_MODE=cli (with sudo: sudo -E), see the README."
  fi
  audit "refused: no terminal to answer in"
  return 1
}

# ui_confirm OUTVAR "question" [default y|n]  → OUTVAR = y | n
#   y / n keys answer at once, arrows/tab toggle, enter accepts
#   Esc, q, Ctrl-D and end of input = n and return 1, never the default. Where n means
#   "go on", the caller must stop on 1. Without a keyboard always n.
ui_confirm() {
  local _var=$1 _msg=$2 _def=${3:-n} _cur _key _rest _a _rc=0
  [[ $_def == y ]] && _cur=0 || _cur=1
  ui_bar
  _need_keys || { printf -v "$_var" n; return 1; }
  if (( ! UI_TTY )); then
    _ui_plain _a 0 "$_msg [$([[ $_def == y ]] && echo Y/n || echo y/N)]: " || [[ -n $_a ]] || { _a=n _rc=1; echo; }
    [[ $_a == [qQ] ]] && _a=n _rc=1
    _a=${_a:-$_def}
    [[ $_a =~ ^[Yy]([Ee][Ss])?$ ]] && printf -v "$_var" y || printf -v "$_var" n
    return "$_rc"
  fi
  ui_cursor_hide
  local _drawn=0 _y _n
  while :; do
    (( _drawn )) && printf '\033[2A'
    _drawn=1
    printf '\r\033[K%s%s%s  %s%s%s\n' "$CYAN" "$S_ACTIVE" "$RESET" "$BOLD" "$_msg" "$RESET"
    if (( _cur == 0 )); then
      _y="$GREEN$S_ON$RESET Yes"; _n="$DIM$S_OFF No$RESET"
    else
      _y="$DIM$S_OFF Yes$RESET"; _n="$GREEN$S_ON$RESET No"
    fi
    printf '\r\033[K%s%s%s  %s %s/ %s\n' "$CYAN" "$S_BAR" "$RESET" "$_y" "$DIM" "$RESET$_n"
    IFS= read -rsn1 -d '' _key || { _cur=1 _rc=1; break; }
    case $_key in
      y|Y) _cur=0; break;;
      n|N) _cur=1; break;;
      q|Q|''|$'\x04') _cur=1 _rc=1; break;;
      $'\n'|' ') break;;
      $'\t'|h|l) _cur=$(( 1 - _cur ));;
      $'\e')
        _rest=''; IFS= read -rsn2 -t 0.05 _rest || true
        case $_rest in
          '[A'|'[B'|'[C'|'[D'|'OA'|'OB'|'OC'|'OD') _cur=$(( 1 - _cur ));;
          '') _cur=1 _rc=1; break;;
        esac;;
    esac
  done
  printf '\033[2A\r\033[J%s%s%s  %s\n' "$GREEN" "$S_DONE" "$RESET" "$_msg"
  ui_line "$DIM$( (( _cur == 0 )) && echo Yes || echo No )$RESET"
  ui_cursor_show
  (( _cur == 0 )) && printf -v "$_var" y || printf -v "$_var" n
  return "$_rc"
}

# ui_confirm_typed OUTVAR "question"  → y only for a typed "yes" + Enter, else n
#   For a question whose Yes runs a file as root: one key is not enough, it can
#   come late from a key that was held down before, with "| tee log" too. An
#   answer that is piped in never counts, as in ui_confirm.
ui_confirm_typed() {
  local _out=$1 _q=$2 _a='' _how="type yes and press Enter to run it, anything else means No"
  _need_keys || { printf -v "$_out" n; return 0; }
  (( UI_TTY )) || { _q+=" ($_how)" _how=''; }   # the plain prompt shows no hint
  ui_text _a "$_q" "" 0 "$_how" || _a=''
  _a=${_a//[[:space:]]/}
  [[ ${_a,,} == yes ]] && printf -v "$_out" y || printf -v "$_out" n
}

##############  UTILS  ########################
# 3.0.0: same names/signatures as before — every call site now renders
# clack-style without touching the logic around it.
log()     { ui_line "${2:-}${1}${RESET}"; }
success() { _ui_sym "$GREEN"  "$S_OK"   "$1"; }
error()   { _ui_sym "$RED"    "$S_ERR"  "$1"; }
warn()    { _ui_sym "$YELLOW" "$S_WARN" "$1"; }
info()    { _ui_sym "$BLUE"   "$S_INFO" "$1"; }

# spinner v4 (3.0.0): clack frames ◒◐◓◑ (ASCII - \ | / with ACRONIS_ASCII=1)
# + elapsed seconds; silent wait when output is not a terminal
spinner() {
  local pid=$1 label=${2:-working} t0=$SECONDS i=0
  if (( ! UI_TTY )); then
    printf '%s  %s ...\n' "$S_INFO" "$label"
    while kill -0 "$pid" 2>/dev/null; do sleep 1; done
    return 0
  fi
  ui_cursor_hide
  while kill -0 "$pid" 2>/dev/null; do
    printf '\r\033[K%s%s%s  %s %s%ds%s' "$MAGENTA" "${S_SPIN[i++ % ${#S_SPIN[@]}]}" "$RESET" \
      "$label" "$DIM" "$((SECONDS-t0))" "$RESET"
    sleep 0.12
  done
  printf '\r\033[K'
  ui_cursor_show
}

# run cmd in background + spinner; prints ◇ done / ■ failed; RETURNS real rc
# 3.1.1: the command's stdout/stderr go to a temp file, NOT the terminal —
# programs that print while the spinner redraws its line with \r (e.g. the
# Acronis uninstaller's "Done") broke the line: "... 0sDone" + a second
# spinner line. On failure the last 10 lines are shown under the ■ line.
run_bg() {
  local label=$1; shift
  local t0=$SECONDS rc pid out
  out=$(mktemp); CLEANUP_FILES+=("$out")
  "$@" >"$out" 2>&1 & pid=$!; BG_PID=$pid
  spinner "$pid" "$label"
  wait "$pid"; rc=$?; BG_PID=''
  if (( rc == 0 )); then
    printf '%s%s%s  %s %s%ds%s\n' "$GREEN" "$S_DONE" "$RESET" "$label" "$DIM" "$((SECONDS-t0))" "$RESET"
  else
    printf '%s%s%s  %s %sfailed, exit %d (%ds)%s\n' "$RED" "$S_ERR" "$RESET" "$label" "$DIM" "$rc" "$((SECONDS-t0))" "$RESET"
    [[ -s $out ]] && tail -n 10 "$out" | ui_pipe
  fi
  rm -f "$out"
  return "$rc"
}

pause() {
  [[ $MODE == cli || $MODE == manual ]] && return 0
  (( NO_KEYS )) && return 0   # refused: nobody is there to press one
  ui_bar
  printf '%s%s%s  %sPress any key to return to the menu%s' "$GRAY" "$S_END" "$RESET" "$DIM" "$RESET"
  read -rsn1 _ || true
  echo
}

# 3.0.0: files that must never outlive the script (token options-file,
# askpass helper, staging dirs) — removed on ANY exit, Ctrl-C included
CLEANUP_FILES=() BG_PID=''   # BG_PID: background program that must not outlive us
TTY_SAVE=''                  # terminal settings to restore (stty -g)
STOP_WAIT=60                 # seconds a program gets to end by itself before it is killed
STOP_GRACE=0                 # after Ctrl-C: seconds before the first TERM
VENDOR_LOCK=/tmp/trueimage_inst.lock   # of the Acronis wrapper: holds its PID
LIVE_LOG='' LIVE_NAME=''     # log still being written, copied to the output folder on exit
on_exit() {
  local f inst=${I_PID:-}
  # The terminal may be gone (PIPE), and a second Ctrl-C must not cut this short
  trap '' INT TERM HUP PIPE
  [[ -n $TTY_SAVE ]] && stty "$TTY_SAVE" 2>/dev/null
  ui_cursor_show
  if [[ -n $inst ]]; then
    warn "Stopping the installer ... (up to $STOP_WAIT s, please wait)"
    _stop_tree "$inst"
    sleep 0.3   # let the output pipe drain
    log_msg "Interrupted: the installer was stopped, the install is not complete"
    audit "install: interrupted, installer stopped"
    _save_run_files
    error "The installer was stopped, the install is NOT complete"
    [[ ${REINSTALL:-0} == 2 ]] && ui_line "The old agent is already removed. Its config & registration are still on disk."
    ui_line "Run it again when you are ready.${I_LOG_ROOT:+ Log: $I_LOG_ROOT}"
  elif [[ ${REINSTALL:-0} == 2 && -n $BG_PID ]]; then
    warn "Interrupted while the old agent was being removed: it may be partly removed"
    ui_line "Its config & registration are kept. Run Reinstall or Install agent again."
  fi
  # download, component list, uninstaller, ...
  if [[ -n $BG_PID ]]; then _stop_tree "$BG_PID"; wait "$BG_PID" 2>/dev/null; fi
  [[ -n ${I_LOG:-} ]] && _sync_log
  [[ -n $LIVE_LOG ]] && _publish "$LIVE_LOG" "$LIVE_NAME"
  for f in ${CLEANUP_FILES[@]+"${CLEANUP_FILES[@]}"}; do
    [[ -e $f ]] || continue
    if [[ -f $f ]] && command -v shred >/dev/null 2>&1; then shred -u "$f" 2>/dev/null || rm -f "$f"
    else rm -rf "$f"; fi
  done
  for f in ${PRIVATE_DIRS[@]+"${PRIVATE_DIRS[@]}"}; do _drop_private "$f" "$inst"; done
}
_interrupted() { trap '' INT TERM HUP PIPE; echo; _ui_sym "$RED" "$S_CANCEL" "Interrupted"; exit "$1"; }
trap on_exit EXIT
# Ctrl-C reaches the programs directly as well, so they may be cleaning up already
trap 'STOP_GRACE=2; _interrupted 130' INT
trap '_interrupted 130' TERM
trap '_interrupted 129' HUP

# Sets TREE to the given processes and everything they started, as pid:starttime
# (a PID alone could be reused). Zombies do not count.
_tree() {   # pid[:starttime]... -> TREE, every parent before its children
  local f s p more=1
  local -a a
  local -A par=() id=() in=()
  TREE=()
  for f in /proc/[0-9]*/stat; do
    { IFS= read -r s < "$f"; } 2>/dev/null || continue
    p=${s%% *}
    read -ra a <<< "${s##*) }"   # after the name: state ppid ... starttime = field 22
    [[ ${#a[@]} -ge 20 && ${a[0]} != [ZX] ]] || continue
    par[$p]=${a[1]} id[$p]=$p:${a[19]}
  done
  for f in "$@"; do
    p=${f%%:*}; s=${id[$p]:-}
    [[ -n $s && ( $f == "$p" || $f == "$s" ) && -z ${in[$p]:-} ]] && { in[$p]=1; TREE+=("$s"); }
  done
  while (( more )); do
    more=0
    for p in "${!par[@]}"; do
      [[ -z ${in[$p]:-} && -n ${in[${par[$p]}]:-} ]] && { in[$p]=1; more=1; TREE+=("${id[$p]}"); }
    done
  done
}
# The Acronis wrapper does not start while its lock file exists, and it could
# not remove the file if it was killed, or if a second Ctrl-C hit its rm. So
# remove the file, but only if it holds the PID of the wrapper that this run
# started and that has just ended: then it cannot belong to another install.
_drop_vendor_lock() {   # pid
  local o p
  o=$(stat -c '%f|%u|%s' -- "$VENDOR_LOCK" 2>/dev/null) || return 0
  # a regular file (mode 8...) of root, so no other user can swap it in /tmp for a FIFO or a link
  [[ $o =~ ^8[0-9a-f]{3}\|0\|[0-9]{1,2}$ ]] || return 0
  p=$(timeout 2 head -c 32 -- "$VENDOR_LOCK" 2>/dev/null)
  [[ $p == "$1" ]] || return 0
  rm -f -- "$VENDOR_LOCK" && log_msg "Removed the lock file of the stopped installer: $VENDOR_LOCK"
}
# Ends a program and all it started. The Acronis wrapper is a shell: it acts on
# TERM only after its child has ended, so every process gets the signal, parents
# first: else the wrapper could go on with its next step when the child ends. What
# starts later is probably its cleanup (rm of the lock file), so that gets 5 s
# before its own TERM. What still runs after STOP_WAIT seconds is killed, the
# first process last. The lock file is looked at only when all have ended.
_stop_tree() {   # pid
  local t0=$SECONDS p first=1 known=("$1")
  local -a TREE=()
  local -A due=()   # when to send TERM, "sent" = done
  while :; do
    _tree "${known[@]}"
    (( ${#TREE[@]} )) || { _drop_vendor_lock "$1"; return 0; }
    for p in "${TREE[@]}"; do
      [[ -n ${due[$p]:-} ]] || due[$p]=$(( SECONDS + (first ? STOP_GRACE : 5) ))
    done
    known=("${TREE[@]}") first=0
    for p in "${TREE[@]}"; do
      if (( SECONDS - t0 >= STOP_WAIT )); then
        [[ ${p%%:*} == "$1" ]] && (( ${#TREE[@]} > 1 || SECONDS - t0 < STOP_WAIT + 3 )) && continue
        kill -KILL "${p%%:*}" 2>/dev/null
      elif [[ ${due[$p]} != sent && $SECONDS -ge ${due[$p]} ]]; then
        due[$p]=sent; kill -TERM "${p%%:*}" 2>/dev/null; kill -CONT "${p%%:*}" 2>/dev/null
      fi
    done
    (( SECONDS - t0 >= STOP_WAIT + 10 )) && return 1   # hangs in the kernel
    sleep 0.2
  done
}

# Trust checks for a local file that root is about to run. The output dir is
# in the sudo user's home, so they can always rename it and put another one
# in its place: checking a PATH and then running that PATH is never safe.
# So the file is opened once (descriptor 9), the OPEN file is checked, and a
# verified private copy made from that descriptor is what gets executed.
# bash cannot open with O_NOFOLLOW: instead the path is lstat-ed first and
# the opened file must be that same inode.
# "The sudo user" below is the user whose folder out_dir picked: SUDO_USER, or
# USER after a plain `su`, which sets no SUDO_USER.
TRUST_WHY='' TRUST_WARN='' TRUST_UID='' TRUST_SIZE=0
PRIVATE_DIRS=() COPY_SIZE='' COPY_SHA=''
_no() { TRUST_WHY=$1; return 1; }
# uid of that user, 0 if there is none. A bare number is not an account name.
_trust_uid() {
  local n=${SUDO_USER:-${USER:-root}} u=0
  [[ $n =~ ^[0-9]+$ ]] || u=$(id -u -- "$n" 2>/dev/null)
  [[ $u =~ ^[0-9]+$ ]] || u=0
  echo "$u"
}
_user_name() { local n; n=$(id -un -- "$1" 2>/dev/null) || n="uid $1"; echo "$n"; }

# Second layer: every folder up to / belongs to root or to the sudo user
# and is not world-writable (group-writable = warning). $2=1 also
# accepts a root-owned sticky folder (/tmp), only for a file the admin named.
_trusted_dir() {   # dir [allow_sticky]
  local d=$1 st=${2:-0} iu p u m
  TRUST_WARN=''
  iu=$(_trust_uid)
  [[ $d == /* ]] || d=$PWD/$d
  while [[ $d == */ && $d != / ]]; do d=${d%/}; done
  [[ -L $d ]] && { _no "folder $d is a symlink"; return 1; }
  p=$d
  while [[ -n $p ]]; do
    [[ -L $p && $(stat -c %u -- "$p" 2>/dev/null) != 0 ]] \
      && { _no "path component $p is a symlink not owned by root"; return 1; }
    p=${p%/*}
  done
  p=$(readlink -f -- "$d") && [[ -d $p ]] || { _no "folder $d not found"; return 1; }
  while :; do
    read -r u m < <(stat -c '%u %a' -- "$p" 2>/dev/null) || { _no "cannot check folder $p"; return 1; }
    [[ $u == 0 || $u == "$iu" ]] || { _no "folder $p belongs to another user ($(_user_name "$u"))"; return 1; }
    if (( 8#$m & 8#002 )) && ! (( st && u == 0 && (8#$m & 8#1000) )); then
      _no "folder $p is writable by everyone (mode $m)"; return 1
    fi
    (( (8#$m & 8#022) == 8#020 )) && TRUST_WARN="folder $p is writable by its group (mode $m)"
    [[ $p == / ]] && return 0
    p=${p%/*}; p=${p:-/}
  done
}

# Opens $1 on descriptor 9 and checks the open file: the inode seen before
# opening, regular, one link, not group/world-writable, owned by root or the
# sudo user. Sets TRUST_UID / TRUST_SIZE. The caller closes descriptor 9.
_trust_open() {   # file [allow_sticky]
  local f=$1 iu before id t u m h s
  iu=$(_trust_uid)
  [[ -L $f ]] && { _no "it is a symlink"; return 1; }
  _trusted_dir "$(dirname -- "$f")" "${2:-0}" || return 1
  read -r before t < <(stat -c '%d:%i %f' -- "$f" 2>/dev/null) || { _no "it does not exist"; return 1; }
  (( (16#$t & 16#F000) == 16#8000 )) || { _no "it is not a regular file"; return 1; }
  # If the folder's owner swaps in a FIFO right here, the open blocks: bash has
  # no non-blocking open. Nothing is run, and Ctrl-C ends the wait.
  { exec 9<"$f"; } 2>/dev/null || { _no "it cannot be opened"; return 1; }
  read -r id t u m h s < <(stat -L -c '%d:%i %f %u %a %h %s' /proc/self/fd/9 2>/dev/null) || id=''
  if   [[ -z $id || $id != "$before" ]];     then _no "it was replaced while being opened"
  elif (( (16#$t & 16#F000) != 16#8000 ));   then _no "it is not a regular file"
  elif [[ $u != 0 && $u != "$iu" ]];         then _no "it belongs to $(_user_name "$u")"
  elif (( 8#$m & 8#022 ));                   then _no "it is writable by other users (mode $m)"
  elif [[ $h != 1 ]];                        then _no "it has more than one hard link"
  else TRUST_UID=$u TRUST_SIZE=$s; return 0; fi
  exec 9<&-
  return 1
}
_trusted_file() { _trust_open "$@" || return 1; exec 9<&-; }

# Work folder for everything root executes, in /var/lib because that whole path
# belongs to root (the output dir can be renamed, /tmp may be mounted noexec):
#   <name>.bin  .token-optfile  home/ = HOME  tmp/ = TMPDIR and --tmp-dir
# The output dir only gets copies (_publish) and nothing is run there. The name
# holds the PID of this session, so that Clean artifacts in another session
# leaves it alone. (Keeping a descriptor open instead would leak it into the
# installer and the services it starts.)
_private_dir() {   # OUTVAR
  local _w
  _w=$(mktemp -d "/var/lib/acronis-installer.$$.XXXXXX") || { _no "cannot create a work folder in /var/lib"; return 1; }
  PRIVATE_DIRS+=("$_w")
  printf -v "$1" '%s' "$_w"
}
# is a process still running from, or reading, a file in this folder?
_alive() { [[ -n ${1:-} ]] && readlink "/proc/$1/exe" >/dev/null 2>&1; }   # false for a zombie
# set +f: the caller may have turned globbing off, and then nothing is found
_private_busy() { [[ -n $(set +f; find /proc/[0-9]*/exe /proc/[0-9]*/fd -maxdepth 1 -lname "$1/*" -print -quit 2>/dev/null) ]]; }
# Removes a private folder, but never under a running installer: then a
# detached waiter removes it as soon as the last process is done with it.
_drop_private() {   # dir [pid of the installer]
  local d=$1 pid=${2:-}
  [[ $d == /var/lib/acronis-installer.* && -d $d ]] || return 0
  if _alive "$pid" || _private_busy "$d"; then
    ( trap '' INT TERM HUP
      sleep 2
      while _alive "$pid" || _private_busy "$d"; do sleep 2; done
      rm -rf -- "$d" ) </dev/null >/dev/null 2>&1 &
    audit "private folder $d still in use, removed when its program ends"
    warn "A program is still running in the private folder $d"$'\n'"The folder is removed when it ends."
  else
    rm -rf -- "$d"
  fi
}

# Room in /var/lib for <factor> times this many bytes plus some MB?
_room() {   # bytes MB [factor]
  local n f
  n=$(( $1 * ${3:-2} / 1024 + $2 * 1024 ))
  f=$(df -Pk /var/lib 2>/dev/null | awk 'NR==2 {print $4}')
  [[ $f =~ ^[0-9]+$ ]] && (( f >= n )) && return 0
  _no "not enough free space in /var/lib: $(( n / 1024 )) MB needed, $(( ${f:-0} / 1024 )) MB free"
}

# The only way a program from a private folder is started. The Acronis wrapper
# unpacks the real installer to $HOME, that one loads its libraries from $HOME
# and unpacks its packages to --tmp-dir, all by path. So all of these point into
# the private folder, which is checked again right before the start: safe
# because only root can write there or in any folder above it, not because of
# the variables. Never returns: replaces the (sub)shell, so $! is the program.
# "vendor" gives the program the variables in VENDOR_ENV back, but only after the
# check, because that starts programs too. It is an argument and not a variable,
# since the user could have set a variable.
_private_exec() {   # private-dir vendor|clean program [args]
  local w=$1 d; shift
  for d in "$w" "$w/home" "$w/tmp"; do
    [[ $d == "$w" || -e $d ]] || mkdir -m 700 -- "$d"
    if [[ $w != /var/lib/acronis-installer.* || -L $d || ! -d $d || $(stat -c '%u %a' -- "$d" 2>/dev/null) != '0 700' ]]; then
      error "Not started: private folder $d is gone or has changed"; exit 126
    fi
  done
  cd -- "$w" || exit 126
  if [[ $1 == vendor ]]; then
    (( ${#VENDOR_ENV[@]} )) && export -- "${VENDOR_ENV[@]}"
    # not exported here: bash may open the file that TZ names (seen on EL)
    [[ -n ${TZ+x} ]] && set -- "$1" "TZ=$TZ" "${@:2}"
  fi
  shift
  exec env HOME="$w/home" TMPDIR="$w/tmp" \
    PATH=$SYS_PATH "$@"
}
_vendor_exec() { _private_exec "${I_RUN%/*}" vendor "$I_RUN" "$@"; }
# The same on the terminal, for the Acronis wizard. It runs in the background of
# this script (still in the foreground of the terminal), because bash acts on a
# signal only after a foreground program has ended. trap -: Ctrl-C is ignored in
# the background otherwise (bash 4.2 leaves it ignored; the script stops it then).
_vendor_tty() {
  local rc
  [[ -t 0 ]] && TTY_SAVE=$(stty -g 2>/dev/null)
  ( trap - INT QUIT; _vendor_exec "$@" ) <&0 & I_PID=$!
  wait "$I_PID"; rc=$?; I_PID='' TTY_SAVE=''
  return "$rc"
}

# Goes into the output folder, or a folder in it, and stays there: "." cannot be
# swapped any more. It must be the real folder, not a link, and belong to root or
# the user. $PWD does not tell: cd -P works out the path first and goes there
# after that, so a link put there in between leads into another folder. The
# kernel knows where "." really is. Everything root changes or packs in the
# output folder starts here, and then uses names relative to ".". Sets o (owner)
# and m (mode) for the caller. Only for a subshell.
_enter() {   # dir
  local p d=$1 below=''
  [[ $1 == "$OUT_DIR"/* ]] && d=$OUT_DIR below=${1#"$OUT_DIR"}
  cd -P -- "$1" || return 1
  p=$(readlink -f -- "$(dirname -- "$d")")
  [[ $(readlink /proc/self/cwd) == "${p%/}/$(basename -- "$d")$below" ]] || return 1
  read -r o m < <(stat -c '%u %a' .)
  [[ $o == 0 || $o == "$(_trust_uid)" ]]
}

# Copies a file into the output folder. The user controls that folder, so a
# planted link, FIFO or hard link must never be followed or written to: the
# copy is made under a new name and then renamed over the target. If the user
# can write there, it is done with their rights, otherwise by root for them.
# The mode is 666 minus the umask, normally 644 (chmod =rw does that).
# "root" = the copy stays root's (installers, see _trusted_copy).
_publish() {   # source name [dir] [root]
  local src=$1 name=$2 dir=${3:-$OUT_DIR} own=${4:-user} u=${SUDO_USER:-${USER:-root}}
  (
    _enter "$dir" || exit 1
    if [[ $own == user && $(_trust_uid) != 0 ]] && runuser -u "$u" -- test -w .; then
      exec runuser -u "$u" -- sh -c 'umask "$2"; t=$(mktemp ./.acronis-part.XXXXXX) || exit 1
        cat > "$t" && chmod =rw "$t" && mv -fT -- "$t" "$1" && exit 0; rm -f -- "$t"; exit 1' _ "./$name" "$(umask)" < "$src"
    fi
    # root may only chown where nobody else can touch the entries
    [[ $own == root ]] || (( o == 0 && (8#$m & 8#022) == 0 )) || exit 1
    t=$(mktemp -u ./.acronis-part.XXXXXX)
    cp --remove-destination --no-preserve=mode,ownership -T -- "$src" "$t" \
      && { [[ $own == root || $(_trust_uid) == 0 ]] || chown -h -- "$(_trust_uid):$(id -g -- "$u")" "$t"; } \
      && mv -fT -- "$t" "./$name" && exit 0
    rm -f -- "$t"; exit 1
  ) </dev/null >/dev/null 2>&1 && return 0
  warn "Could not copy $name to $dir"
  return 1
}

# Appends stdin to a log in the output folder. Every write of root into that
# folder goes through _publish, _append or _out_mkdir, never through a plain
# redirection, which follows a planted link. Here too the user's own rights are
# used, so a swapped name leads nowhere they could not write themselves. A link,
# a FIFO or a log that belongs to root (older versions) is replaced by a file of
# the user, with the old text of the log. The user can stop or block their own
# process, hence the time limit.
_append() {   # name
  local u=${SUDO_USER:-${USER:-root}} o m rc
  (
    _enter "$OUT_DIR" || exit 1
    if [[ $(_trust_uid) != 0 ]]; then
      timeout -k 2 20 runuser -u "$u" -- sh -c '[ -w . ] || exit 3
        umask "$2"
        if [ -h "$1" ] || [ ! -f "$1" ] || [ ! -w "$1" ]; then
          t=$(mktemp ./.acronis-part.XXXXXX) || exit 1
          if [ ! -h "$1" ] && [ -f "$1" ]; then
            cat -- "$1" > "$t" || mv -fT -- "$1" "$1.old"
          fi
          chmod =rw "$t" && mv -fT -- "$t" "$1" || { rm -f -- "$t"; exit 1; }
        fi
        exec cat >> "$1"' _ "./$1" "$(umask)"
      rc=$?
      (( rc == 3 )) || exit "$rc"
    fi
    # root may only write where nobody else can touch the entries
    (( o == 0 && (8#$m & 8#022) == 0 )) || exit 1
    [[ ! -L ./$1 ]] || exit 1
    [[ ! -e ./$1 || "$(LC_ALL=C stat -c '%F %h' -- "./$1")" =~ ^regular\ (empty\ )?file\ 1$ ]] || exit 1
    cat >> "./$1"
  ) >/dev/null 2>&1
}

# Makes a new folder of the user in the output folder. An existing name, also a
# link, is an error.
_out_mkdir() {   # name mode
  local u=${SUDO_USER:-${USER:-root}} o m
  (
    _enter "$OUT_DIR" || exit 1
    if [[ $(_trust_uid) != 0 ]] && runuser -u "$u" -- test -w .; then
      exec runuser -u "$u" -- mkdir -m "$2" -- "./$1"
    fi
    (( o == 0 && (8#$m & 8#022) == 0 )) || exit 1
    mkdir -m "$2" -- "./$1" || exit 1
    [[ $(_trust_uid) == 0 ]] || chown -h -- "$(_trust_uid):$(id -g -- "$u")" "./$1"
  ) </dev/null >/dev/null 2>&1
}

# stdin -> stdout without tokens and passwords: the value in I_SECRET, what
# follows a token / password / secret / API key name or option, an Authorization
# header, "Bearer ...", the password in user:password@host, and anything shaped
# like a registration token. Every other byte stays as it is.
# Bash only: as an argument of sed the token would show up in ps.
#   key="a b"  key: 'a b'  "key":"a \"b\""  --key a  key is a  <key>a</key>
#   <x key="a"/>  <key value="a"/>  name="key" value="a"
# Without quotes a value ends at the next space: nothing marks its real end. Only
# after "key: no abc" (a status word, then others) the rest of the line goes.
# The patterns get very slow on long lines. So a line over 4096 bytes with one
# of the names in it is replaced as a whole, never printed in part.
I_SECRET=''
_redact() {
  local LC_ALL=C l o x v w t nl=$'\n' big part i m n eof=0
  local q="\\\\?[\"']" s='[[:space:]]*' S='[[:space:]]+'
  local old='([Tt][Oo][Kk][Ee][Nn]|[Pp][Aa][Ss][Ss]([Ww][Oo][Rr][Dd]|[Ww][Dd]|[Pp][Hh][Rr][Aa][Ss][Ee]))'
  local key="($old|"'[Ss][Ee][Cc][Rr][Ee][Tt]([-_. ]?([Aa][Cc][Cc][Ee][Ss][Ss][-_. ]?)?[Kk][Ee][Yy])?|([Aa][Pp][Ii]|[Aa][Cc][Cc][Ee][Ss][Ss])[-_. ]?[Kk][Ee][Yy])'
  local weak='([Pp][Aa][Ss][Ss]|[Pp][Ww][Dd])'   # also a part of other words: bypass, compass
  local val="($q)?(${S}[A-Za-z_:.-]+=(\"[^\"]*\"|'[^']*'))*${S}[Vv][Aa][Ll][Uu][Ee]$s=$s"
  local is="$S([Ii][Ss]|[Ww][Aa][Ss])$s:?$S((now|set|changed|reset)$S(to$S)?)?"
  local auth="[Aa][Uu][Tt][Hh][Oo][Rr][Ii][Zz][Aa][Tt][Ii][Oo][Nn]($q)?${s}[:=]$s(($q)?([Bb]earer|BEARER|[Bb]asic|BASIC|[Nn]egotiate|NTLM|[Tt]oken|[Aa]pi[Kk]ey)$S)?"
  local sep="($q)?$s(:=|=>|=+|:)$s" tag="($S([^<>]*[^/<>])?)?>"   # tag: the rest of <key a="b">
  local r1="--[A-Za-z-]*$key$S|$key($sep|$val|$is)" r3="--[A-Za-z-]*$weak$S|$weak($sep|$val)" r r0 all
  # a secret in an attribute: <key password="b">
  local at="($key|$weak)$s(:=|=>|=+|:)$s(\"[^\"]*(\"|\$)|'[^']*('|\$)|[^[:space:]\"'>]+)"
  local br="[Bb][Ee][Aa][Rr][Ee][Rr]($sep|$S([Tt][Oo][Kk][Ee][Nn]$S)?)"
  # a quote only ends a value if something follows that can come after a value
  local e="],;:.!?})>/&|<[:space:]\\"
  local dq="^\"([^\"\\]|\\\\.|\"[^$e])*\"" sq="^'([^'\\]|\\\\.|'[^$e])*'"
  local bare="^([^[:space:]\"'<]|[\"'][^$e]|<[^/[:space:]])+"
  local r2='(^|[^-0-9A-Za-z])([0-9A-Za-z]{4}-[0-9A-Za-z]{4}-[0-9A-Za-z]{4})($|[^-0-9A-Za-z])'
  # user:password@host, also in an address (https:// or https:\/\/)
  local cred="((^|:)\\\\?/\\\\?/[^/@:[:space:]\"<>]*|(^|[][:space:]\"'\`=(,;|{}[<>])[^][:space:]\"'\`=(,;|{}[<>/@:]+):([^[:space:]\"<>]+)@"
  # the names in a long line, in lower case
  local names="token|pass[wp][odh]|authorizat|secret|(api|access)[-_. ]?key|bearer[]\"'\\\\[:space:]:=]|([^ym]|[^b]y|[^o]m)pass[]\"'\\\\[:space:]:=>]|pwd[]\"'\\\\[:space:]:=>]"
  # after "Bearer " these are no token
  local bw=' auth authentication authorization token tokens scheme header headers credential credentials method methods type format flow grant of and or only realm error challenge received '
  # after "key: " and "key is " these are a status, not a secret
  local st=' is was a an the not no none null nil true false yes ok n/a required optional missing empty invalid valid incorrect correct wrong expired accepted rejected denied refused failed failure success successful successfully unknown unset undefined set used unused being now too already only also in on by for from to at with stored saved hidden encrypted masked redacted removed provided given received generated created updated changed checked verified needed mandatory available unavailable found ready done skipped disabled enabled supported unsupported deprecated revoked about still '
  while (( ! eof )); do
    IFS= read -r l || { eof=1 nl=''; [[ -n $l ]] || break; }
    big=() part=() i=-1 o=''
    if (( ${#l} > 4096 )); then
      # A long line is cut in pieces: working on one long string is slow. The whole
      # line is read first, because old bash loses what follows a NUL byte.
      while IFS= read -r -n 4096 v || [[ -n $v ]]; do big+=("$v"); done < <(printf '%s' "$l")
      i=0 n=0 x='  ' w='' m=''
      for v in "${big[@]}"; do
        x+=$v; n=$(( n + ${#v} ))
        x=${x//PWD=\//}; [[ ${x,,} =~ $names ]] && w=y
        x=${v: -20}
        # To find user:password@host, each piece is looked at together with the end of
        # the one before (the / : this is not the start of a word). Of a longer
        # password only the start and the end are kept, it is not printed from here.
        m+=$v
        [[ $m == *:*@* ]] && part+=("$m")
        if [[ ${m: -1000} != *[[:space:]\"\<\>]* && $m =~ ${cred%@}$ && ${#BASH_REMATCH[0]} -gt 1000 ]]; then
          m=${BASH_REMATCH[1]}:${BASH_REMATCH[4]:0:64}${m: -1000}
        else m=/${m: -1000}; fi
      done
      if [[ -n $w ]]; then
        printf '[line of %d bytes removed: it may contain a token or password]%s' "$n" "$nl"; continue
      fi
      l=''
    fi
    [[ -n $I_SECRET ]] && l=${l//"$I_SECRET"/[removed]}
    x=${l,,} r=''
    [[ $x == *token* || $x == *pass[wp][odh]* || $x == *secret* || $x == *a[pc][ic]*key* ]] && r="|$r1"
    [[ $x == *pass[!wp]* || $x == *pwd* ]] && r+="|$r3"
    [[ $x == *authorizat* ]] && r+="|$auth"
    [[ $x == *bearer* ]] && r+="|$br"
    if [[ -n $r ]]; then
      r=${r#|} r0=$r; [[ $l == *'>'* ]] && r+="|($key|$weak)$tag"
      all=$r
      # Two rounds: first only the names in $old, then all. One round would split some
      # lines differently, and what the names in $old hide could be shown again. The
      # second round works on the result of the first, so it can only hide more.
      if [[ $x == *token* || $x == *pass[wp][odh]* || $x == *authorizat* ]] \
        && [[ $x == *'>'* || $x == *secret* || $x == *a[pc][ic]*key* || $x == *pass[!wp]* || $x == *pwd* || $x == *bearer* ]]; then
        r="--[A-Za-z-]*$old$S|$old($sep|$val|$is|$tag)"
        [[ $x == *authorizat* ]] && r+="|$auth"
      fi
      while [[ $l =~ $r ]] || { [[ $r != "$all" ]] && l=$o$l o='' r=$all && [[ $l =~ $r ]]; }; do
        x=${BASH_REMATCH[0]}; v=''
        if [[ $x == *'>' && $r == "$all" ]]; then
          # not <key ...>, just a > or => later in the line: take what is before it
          t=${l%%"$x"*}
          [[ $x != *'=>' && $t =~ \<[A-Za-z0-9_.:-]*$ ]] || { [[ $x =~ $r0 ]] && x=${BASH_REMATCH[0]}; }
        fi
        # <key a="b" value="c">: the value is in the tag, not after it
        [[ $x == *'>' && $x != *'=>' && $x =~ ^($key|$weak)$val ]] && x=${BASH_REMATCH[0]}
        t=${l%%"$x"*}; l=${l:${#t}+${#x}}; o+=$t$x
        w=${l%%[[:space:]]*}
        while [[ $w == *[].,\;:\!?\)] ]]; do w=${w%?}; done
        n="      $t"; n=${n: -6}${x%%[!A-Za-z-]*}; n=${n,,}
        if [[ $n =~ (by|com|tres|sur|over|under)pass$ ]]; then :
        elif [[ $x == PWD[!A-Za-z]* && $l =~ ^$q?/ && ( $t != *[A-Za-z0-9_] || $t == *OLD ) ]]; then :   # a folder
        elif [[ ${x,,} == bearer*[[:space:]] && ( $bw == *" ${w,,} "* || $w =~ ^(realm|scope|error|error_description|error_uri)= ) ]]; then :
        elif [[ $x == *'>' && $x != *'=>' ]]; then   # <key>value</key>
          t=${t##*<}
          if [[ "$o" == *'<'* && $t != *[!A-Za-z0-9_.:-]* ]]; then
            if [[ $l == '<![CDATA['* ]]; then v=${l%%']]>'*}
            elif [[ $l == *'</'* ]]; then v=${l%%'</'*}
            elif [[ $l =~ ^[^[:space:]\<]+[[:space:]]*$ ]]; then v=$l
            fi
            w=${x#"${x%%[[:space:]]*}"}; o=${o:0:${#o}-${#w}}   # the attributes
            while [[ $w =~ $at ]]; do
              x=${BASH_REMATCH[0]}; t=${w%%"$x"*}; w=${w:${#t}+${#x}}
              m=${x%%[=:]*}; n=${x:${#m}}; m+=${n%%[!=:>[:space:]]*}; n=${x:${#m}:1}
              [[ $n == [\"\'] ]] || n=''
              o+=$t$m$n'[removed]'; [[ -n $n && $x == *"$n" && ${#x} -gt $(( ${#m} + 1 )) ]] && o+=$n
            done
            o+=$w
          fi
        elif [[ $l == '\"'* || $l == "\\'"* ]]; then   # JSON inside a string
          w=${l:0:2}; o+=$w; l=${l:2}; v=${l%%"$w"*}
        elif [[ ( $l == \"* && $l =~ $dq ) || ( $l == \'* && $l =~ $sq ) ]]; then
          v=${BASH_REMATCH[0]}; o+=${v:0:1}; v=${v:1:${#v}-2}; l=${l:1}
        elif [[ $l == [\"\']* ]]; then   # no end quote: the rest of the line
          o+=${l:0:1}; l=${l:1}; v=$l
        elif [[ $x == *[[:space:]] && ( $st == *" ${w,,} "* || $w != *[!*]* ) ]]; then
          # "password: not set" is a status, "password: no abc" a value with spaces.
          # The status ends with the line, at a comma or full stop, or at a new name=
          if [[ ${w,,} == @(is|was) && ${x,,} != bearer* ]]; then v=${l%$'\r'}
          elif [[ -n ${w//\*/} && $x == *[:=]* && $x != *[\"\']* && ${x,,} != authorizat*:*([[:space:]]) ]]; then
            m=$l
            while m=${m#"${m%%[![:space:]]*}"}; [[ -n $m ]]; do
              w=${m%%[[:space:]]*}; m=${m#"$w"}
              [[ $w =~ ^[A-Za-z0-9_.-]+= ]] && break
              t=${w#\(}; while [[ $t == *[].,\;:\!?\)\}] ]]; do t=${t%?}; done
              [[ -z $t || $st == *" ${t,,} "* ]] || { v=${l%$'\r'}; break; }
              [[ $w == "$t" ]] || break
            done
          fi
        elif [[ $l =~ ^[,\;]([[:space:]]|$) ]]; then :   # token=, next
        elif [[ $x == *[\"\']*: && $w =~ ^(null|true|false)([],}]|$) ]]; then :
        elif [[ $x == *: && $l =~ ^:[A-Za-z0-9_~:]+\( ]]; then :   # Token::parse()
        elif [[ $x == *[\"\']* && $l == [\{\[]* ]]; then   # "key": {...}
          t='}'; [[ $l == '['* ]] && t=']'
          v=${l%%"$t"*}; [[ $v != "$l" ]] && v+=$t
        elif [[ $x == *= && $t == *[\"\']* && ${t##*[\"\']} != *[!A-Za-z0-9_-]* ]]; then
          w=${t%"${t##*[\"\']}"}; v=${l%%"${w: -1}"*}   # "key=a b"
        elif [[ $l =~ $bare ]]; then v=${BASH_REMATCH[0]}
        fi
        [[ -n $v ]] && { o+='[removed]'; l=${l#"$v"}; }
      done
      l=$o$l
    fi
    (( i < 0 )) && part=("$l")
    for x in "${part[@]}"; do
      [[ $x == *:*@* ]] || continue
      o=''
      while [[ $x =~ $cred ]]; do
        t=${BASH_REMATCH[1]} v=${BASH_REMATCH[4]} w=${BASH_REMATCH[0]}
        m=${x%%"$w"*}; o+=$m$t:; x=${x:${#m}+${#w}}   # not ${x#*"$w"}: slow for a long $w
        # not a password: a port, a path, a mail address, a checksum
        if [[ $v =~ ^[0-9]{1,5}[],/?#\'\;\&\|\)}] ]]; then w=${BASH_REMATCH[0]}; o+=$w x=${v#"$w"}@$x
        elif [[ $t != */* && $v == [/\\]* ]]; then x=$v@$x
        elif [[ $t != */* && ( ${t,,} =~ (mailto|sips?)$ || $x =~ ^sha(256|512): ) ]]; then o+=$v@
        else o+='[removed]@'; (( i < 0 )) || break 2
        fi
      done
      l=$o$x o=''
    done
    if (( i >= 0 )); then
      if [[ $o == *'[removed]@' ]]; then
        printf '[line of %d bytes removed: it may contain a token or password]%s' "$n" "$nl"; continue
      fi
      l='' o=''
    fi
    while :; do
      if (( i >= 0 )); then
        # A long line goes in pieces. The end of a piece (o: its last characters)
        # waits for the next one, so that no secret is cut in two.
        o+=${big[i]}; i=$(( i + 1 ))
        [[ -n $I_SECRET ]] && o=${o//"$I_SECRET"/[removed]}
        if (( i == ${#big[@]} )); then l=$o i=-1
        else
          m=$(( ${#I_SECRET} > 16 ? ${#I_SECRET} : 16 )); (( ${#o} > m + 80 )) || continue
          l=${o:0:${#o}-m}; x=${l: -80}; w=${x##*[!0-9A-Za-z-]}
          [[ $w == "$x" ]] && w=${x: -15}   # inside a word that is too long for a token
          o=$w${o: -m}; l=${l:0:${#l}-${#w}}
        fi
      fi
      v=$o
      if [[ $l == *[0-9A-Za-z]-????-* ]]; then
        o=''
        while [[ $l =~ $r2 ]]; do
          x=${BASH_REMATCH[0]}; o+=${l%%"$x"*}${BASH_REMATCH[1]}'[removed]'; l=${BASH_REMATCH[3]}${l#*"$x"}
        done
        l=$o$l
      fi
      printf '%s' "$l"; o=$v
      (( i < 0 )) && break
    done
    printf '%s' "$nl"
  done
}

# Forget keys typed before a question, until none came for 0.2 s. A key that
# repeats more slowly gets through, so the question also needs a typed yes
# (ui_confirm_typed). Depends on stdin only: the output may be piped (| tee).
# A failed read can also be a typed Ctrl-D, so go on until the read really
# timed out (status > 128).
_drain_keys() {
  local _k _i
  [[ -t 0 ]] || return 0
  for (( _i = 0; _i < 10000; _i++ )); do
    IFS= read -rsn1 -t 0.2 _k
    (( $? > 128 )) && return 0
  done
}

# Is $1 still the copy that _trusted_copy made last?
_copy_intact() {
  local u m s sha
  [[ -f $1 && ! -L $1 && $(stat -c '%u %a' -- "${1%/*}" 2>/dev/null) == '0 700' ]] || return 1
  read -r u m s < <(stat -c '%u %a %s' -- "$1" 2>/dev/null) || return 1
  sha=$(sha256sum < "$1" 2>/dev/null)
  [[ $u == 0 && $m == 700 && $s == "$COPY_SIZE" && ${sha%% *} == "$COPY_SHA" ]]
}

# Checks $1 and sets OUTVAR to a verified private copy. Second argument:
#   root    only root-owned files (cli mode: nobody can be asked)
#   ask     a file of the sudo user needs a Yes first
#   always  needs a Yes whoever owns it
# Returns 1 = refused (TRUST_WHY), 2 = the user did not say Yes.
_trusted_copy() {   # file root|ask|always OUTVAR [allow_sticky]
  local _src=$1 _who=$2 _var=$3 _dir _dst _sha _chk _u _m _s _ok=n
  _trust_open "$_src" "${4:-0}" || return 1
  if [[ $TRUST_UID != 0 && $_who == root ]]; then
    exec 9<&-; _no "it belongs to $(_user_name "$TRUST_UID"), cli mode only runs files owned by root"; return 1
  fi
  [[ -n $TRUST_WARN ]] && warn "$TRUST_WARN"
  # the copy + what is unpacked from it
  _room "$TRUST_SIZE" "$([[ $_who == always ]] && echo 100 || echo 256)" || { exec 9<&-; return 1; }
  ui_line "${DIM}calculating SHA-256 ...${RESET}"
  _sha=$(sha256sum < /proc/self/fd/9); _sha=${_sha%% *}
  [[ ${#_sha} == 64 ]] || { exec 9<&-; _no "its checksum cannot be calculated"; return 1; }
  if [[ $_who == always || $TRUST_UID != 0 ]]; then
    warn "Check this file. It will run as root."
    ui_line "file     $(printf '%q' "$_src")"
    ui_line "owner    $(_user_name "$TRUST_UID")"
    ui_line "size     $(_ui_human "$TRUST_SIZE") ($TRUST_SIZE bytes)"
    ui_line "SHA-256  $_sha"
    _drain_keys   # a key pressed during the checksum is not an answer
    ui_confirm_typed _ok "Run this file as root?"
    if [[ $_ok != y ]]; then exec 9<&-; _no "not confirmed"; return 2; fi
    audit "confirmed: $_src owner=$TRUST_UID sha256=$_sha"
  fi
  _private_dir _dir || { exec 9<&-; return 1; }
  _dst="$_dir/$(basename -- "$_src")"
  cat <&9 > "$_dst" 2>/dev/null; _chk=$?
  exec 9<&-
  if (( _chk != 0 )); then rm -rf -- "$_dir"; _no "copying it to /var/lib failed"; return 1; fi
  chmod 700 "$_dst"
  read -r _u _m _s < <(stat -c '%u %a %s' -- "$_dst")
  _chk=$(sha256sum < "$_dst"); _chk=${_chk%% *}
  if [[ $_u != 0 || $_m != 700 || $_s != "$TRUST_SIZE" || $_chk != "$_sha" ]]; then
    rm -rf -- "$_dir"; _no "it changed while being copied"; return 1
  fi
  COPY_SIZE=$_s COPY_SHA=$_chk
  printf -v "$_var" '%s' "$_dst"
}
trust_hint() {
  ui_line "${DIM}fix: sudo cp <your file> $OUT_DIR/ under a new name (then it belongs to root)${RESET}"
}

# 2.4.0: persistent audit trail — every action + result lands in one log
AUDIT_LOG="/var/log/acronis-tools-$(hostname).log"   # root copy (2.5.1)
audit() {
  local l; l="[$(date '+%F %T')] $*"
  echo "$l" >> "$AUDIT_LOG"
  [[ -n ${OUT_DIR:-} && -d $OUT_DIR ]] && echo "$l" | _append audit.log
  return 0
}

# 2.4.0 / 3.0.0: numbered step label for the guided install flow
# 3.1.0: auto-numbered (the flow length depends on local vs download);
# total shown once known (STEP_TOTAL > 0)
STEP_N=0; STEP_TOTAL=0
step() {
  local t=''
  STEP_N=$(( STEP_N + 1 ))
  (( STEP_TOTAL > 0 )) && t="/$STEP_TOTAL"
  ui_bar
  printf '%s%s%s  %s%s%s  %sstep %d%s%s\n' "$CYAN" "$S_ACTIVE" "$RESET" "$BOLD" "$1" "$RESET" \
    "$DIM" "$STEP_N" "$t" "$RESET"
}

# 2.5.1: per-user output directory — all tool outputs land in the
# real (sudo-invoking) user's ~/acronis-installer so they are visible
# over SFTP without root. Falls back to /root when no SUDO_USER.
# A new folder belongs to that user. An existing one is left as it is.
out_dir() {
  local ru=${SUDO_USER:-${USER:-root}}   # 3.0.0: USER may be unset (set -u)
  local rh; rh=$(getent passwd "$ru" | cut -d: -f6)
  [[ -z $rh || $rh == /nonexistent ]] && rh=/root
  OUT_DIR="$rh/acronis-installer"
  if [[ ! -e $OUT_DIR && ! -L $OUT_DIR ]]; then
    # made with the user's rights: a chown by root could hit something else
    { [[ $(_trust_uid) != 0 ]] && runuser -u "$ru" -- mkdir -m 755 -- "$OUT_DIR" </dev/null >/dev/null 2>&1; } \
      || { mkdir -p -- "$rh"; mkdir -m 755 -- "$OUT_DIR"; } 2>/dev/null   # no chmod: it follows a planted link
  fi
  echo "$OUT_DIR"
}
OUT_DIR=$(out_dir)
audit "output dir: $OUT_DIR"

# 3.0.0: service list (replaces the box table — no column-width math, the
# old one was off by one in the Description column)
svc_table() {
  local svc desc
  ui_section "Services"
  while [[ $# -ge 2 ]]; do
    svc=$1; desc=$2; shift 2
    if systemctl is-active --quiet "$svc" 2>/dev/null; then
      printf '%s%s%s  %s%s %-8s%s  %-22s %s%s%s\n' "$GRAY" "$S_BAR" "$RESET" "$GREEN" "$S_ON" "active" "$RESET" "$svc" "$DIM" "$desc" "$RESET"
    else
      printf '%s%s%s  %s%s %-8s%s  %-22s %s%s%s\n' "$GRAY" "$S_BAR" "$RESET" "$RED" "$S_OFF" "inactive" "$RESET" "$svc" "$DIM" "$desc" "$RESET"
    fi
  done
}

kmod_note() {
  # kmod oneshot service: inactive after build = normal
  if ! systemctl is-active --quiet acronis_kmod_service 2>/dev/null; then
    ui_line "${DIM}acronis_kmod_service inactive is NORMAL — it is a one-shot DKMS helper${RESET}"
    ui_line "${DIM}that builds the snapapi kernel module, then exits. Check: lsmod | grep snapapi${RESET}"
  fi
}

##############  STATUS (menu header)  ##########
# 2.4.2: installed Acronis agent version
agent_version() {
  local v=""
  if [[ -r /opt/acronis/var/aakore/installer.version ]]; then
    local f=/opt/acronis/var/aakore/installer.version maj min pat build
    maj=$(grep -oP 'MAJOR_VERSION=\K[0-9]+' "$f" 2>/dev/null)
    min=$(grep -oP 'MINOR_VERSION=\K[0-9]+' "$f" 2>/dev/null)
    pat=$(grep -oP 'PATCH_VERSION=\K[0-9]+' "$f" 2>/dev/null)
    build=$(grep -oP 'BUILD_NUMBER=\K[0-9]+' "$f" 2>/dev/null)
    [[ -n $maj ]] && v="$maj.$min.$pat${build:+ build $build}"
  fi
  if [[ -z $v ]]; then
    v=$(dpkg-query -W -f'${Version}' 'acronis-mms' 2>/dev/null) || true
    [[ -z $v ]] && v=$(rpm -q --qf '%{VERSION}' acronis-mms 2>/dev/null) || true
  fi
  if [[ -z $v ]]; then
    v=$(/opt/acronis/aakore version 2>/dev/null | grep -oP 'version \K[0-9.+]+' ) || true
  fi
  echo "$v"
}

status_host() {
  local ip
  ip=$(ip route get 1.1.1.1 2>/dev/null | grep -oP 'src \K[0-9.]+')
  echo "$(hostname) ${DIM}${S_DOT} ${ip:-no route}${RESET}"
}
status_agent() {
  local ver; ver=$(agent_version)
  if systemctl is-active --quiet acronis_mms 2>/dev/null; then
    echo "${GREEN}${S_ON} running${RESET}  ${DIM}acronis_mms${ver:+ ${S_DOT} v$ver}${RESET}"
  elif [[ -n $ver ]]; then
    echo "${RED}${S_OFF} stopped${RESET}  ${DIM}acronis_mms inactive ${S_DOT} v$ver${RESET}"
  else
    echo "${YELLOW}${S_OFF} not installed${RESET}"
  fi
}
# 2.9.7: TCP probe :443, 3s timeout — menu stays snappy if portal is down
status_portal() {
  if timeout 3 bash -c "exec 3<>/dev/tcp/${PORTAL_HOST}/443" 2>/dev/null; then
    echo "${GREEN}${S_ON} reachable${RESET}  ${DIM}https://${PORTAL_HOST}${RESET}"
  else
    echo "${RED}${S_OFF} unreachable${RESET}  ${DIM}https://${PORTAL_HOST}${RESET}"
  fi
}

##############  MAIN MENU  ####################
# 3.0.0: arrow-key menu with shortcut letters. Every item is reachable by
# its letter (the old numbered menu could not reach [10] with read -n1).
MENU_ITEMS=(
  "i|Install agent|guided multi-portal install"
  "u|Uninstall agent|remove agent completely (yes/no)"
  "e|Reinstall agent|keep config & registration, install again"
  "g|Re-register agent|new token / other tenant, no reinstall"
  "s|Check services|service status + health verdict"
  "v|Check components|inventory installed components"
  "a|acropsh health check|official Acronis health check"
  "c|CVT port checker|MSP ports to the portal"
  "r|Collect sysinfo|official system report (KB)"
  "l|Collect service logs|agent logs + anomaly summary"
  "d|Backup traffic debug|live RX/TX monitor for stuck backups"
  "t|Transfer outputs|send logs + reports via SCP"
  "k|Clean artifacts|remove leftover tool files"
  "h|Help|guide per feature + contacts"
  "q|Exit|quit to the shell"
)
LAST_MENU=0

show_main_menu() {
  local t0 ms host agent portal sel key rc
  t0=$(date +%s%N)
  host=$(status_host); agent=$(status_agent); portal=$(status_portal)
  ms=$(( ($(date +%s%N) - t0) / 1000000 ))
  clear
  ui_intro "ACRONIS AGENT TOOLS" "v$VERSION"
  ui_line "${DIM}Acronis Cyber Protect agent toolkit ${S_DOT} dcloud.co.id ${S_DOT} updated $UPDATED${RESET}"
  ui_bar
  ui_line "${GREEN}${S_ARROW}${RESET}  ${BOLD}Host${RESET}     $host"
  ui_line "${GREEN}${S_ARROW}${RESET}  ${BOLD}Agent${RESET}    $agent"
  ui_line "${GREEN}${S_ARROW}${RESET}  ${BOLD}Portal${RESET}   $portal"
  ui_line "${DIM}${S_ARROW}  $(TZ=Asia/Jakarta date '+%a %d %b %Y %H:%M') WIB ${S_DOT} ready in ${RESET}${BOLD}${ms} ms${RESET}"

  ui_select sel "What do you want to do?" "$LAST_MENU" "${MENU_ITEMS[@]}"; rc=$?
  if (( rc == 2 )); then
    (( NO_KEYS )) && exit 1   # already said why
    audit "MENU: end of input"
    error "The input has ended, so the menu cannot go on"
    ui_line "The menu needs a terminal. Without one, use ACRONIS_MODE=cli (with sudo: sudo -E)."
    exit 1
  fi
  (( rc )) && return 0
  LAST_MENU=$sel
  key=${MENU_ITEMS[$sel]%%|*}
  case "$key" in
    i) audit "MENU: install_agent start";  install_agent  && audit "ACTION install_agent: OK"   || { audit "ACTION install_agent: FAILED"; };;
    u) audit "MENU: uninstall_agent start"; uninstall_agent && audit "ACTION uninstall_agent: OK" || { audit "ACTION uninstall_agent: FAILED"; };;
    e) audit "MENU: reinstall_agent start"; reinstall_agent && audit "ACTION reinstall_agent: OK" || { audit "ACTION reinstall_agent: FAILED"; };;
    g) audit "MENU: reregister_agent start"; reregister_agent && audit "ACTION reregister_agent: OK" || { audit "ACTION reregister_agent: FAILED"; };;
    s) audit "MENU: check_services"; check_services;;
    v) audit "MENU: check components"; check_components;;
    a) audit "MENU: acropsh start"; run_acropsh && audit "ACTION acropsh: OK" || { audit "ACTION acropsh: FAILED"; };;
    c) audit "MENU: cvt start"; run_cvt_tool && audit "ACTION cvt: OK" || { audit "ACTION cvt: FAILED"; };;
    r) audit "MENU: collect sysinfo start"; collect_sysinfo && audit "ACTION collect_sysinfo: OK" || { audit "ACTION collect_sysinfo: FAILED"; };;
    l) audit "MENU: collect service logs start"; collect_service_logs && audit "ACTION collect_service_logs: OK" || { audit "ACTION collect_service_logs: FAILED"; };;
    d) audit "MENU: backup traffic debug start"; run_backup_traffic_debug && audit "ACTION backup_traffic_debug: OK" || { audit "ACTION backup_traffic_debug: FAILED"; };;
    t) audit "MENU: transfer outputs start"; transfer_outputs && audit "ACTION transfer_outputs: OK" || { audit "ACTION transfer_outputs: FAILED"; };;
    k) audit "MENU: cleanup artifacts"; cleanup;;
    h) audit "MENU: help"; show_help;;
    q) audit "MENU: exit"; ui_outro "Bye! ${DIM}audit log: $OUT_DIR/audit.log${RESET}"; exit 0;;
  esac
}

##############  FETCH HELPER  ##################
# The only way curl and wget are started. They run as root, but sudo -E and
# plain su can keep HOME and the variables of the user, and a ~/.curlrc or
# ~/.wgetrc can write any file. So: no config files, HOME of root, and only
# the variables listed here. Proxies stay, many servers need them; the CA
# certificates are always those of the system and always checked, and nothing is
# fetched without https, not even after a redirect. So neither a proxy nor the
# network can fake a page or a download.
# Never returns: call it in a subshell, then $! is curl or wget itself.
_fetch() {   # curl|wget args
  local p=$1 v; shift
  for v in $(compgen -e); do
    case $v in
      PATH|LANG|LC_ALL|LC_CTYPE|http_proxy|https_proxy|HTTPS_PROXY|all_proxy|ALL_PROXY|no_proxy|NO_PROXY) ;;
      *) export -n "${v?}";;
    esac
  done
  export HOME=/root
  [[ $p == curl ]] && exec curl -q --proto '=https' "$@"   # -q only works as the first option
  set -- --max-redirect=0 "$@"   # wget cannot limit redirects to https
  wget --no-config --version >/dev/null 2>&1 && exec wget --no-config "$@"
  export WGETRC=/dev/null   # wget 1.14 (CentOS 7) has no --no-config
  exec wget "$@"
}
# Version and file lists of a portal. Never a second try without checking the
# certificate: whoever controls the network could then forge these lists, for
# example to offer only an old version. Returns 51, 60 or 77 for a bad certificate
# (see _cert_hint).
# Redirects are followed one by one, and only to a plain https address on the
# same host (any port): never to http, to another host, or with a query.
# Without curl there are none, wget cannot limit them.
# Runs under run_bg: what it prints is shown if it fails.
fetch_page() {   # url file
  local url=$1 rc r code next host hop=0
  if ! command -v curl >/dev/null 2>&1; then
    ( _fetch wget -qO "$2" "$url" 2>/dev/null ); rc=$?   # _fetch ends in exec
    (( rc == 5 )) && rc=60   # wget: bad certificate
    return "$rc"
  fi
  host=$(_url_host "$url")
  while (( hop++ < 6 )); do
    : > "$2"   # curl leaves the file alone when the answer is empty
    r=$(_fetch curl -s --retry 3 --connect-timeout 15 --max-time 300 -o "$2" -w '%{http_code} %{redirect_url}' "$url" 2>/dev/null); rc=$?
    (( rc == 0 )) || return "$rc"
    code=${r%% *} next=${r#* }
    case $code in
      2??) return 0;;
      301|302|303|307|308) ;;
      *) echo "The server answered with HTTP code $code"; return 22;;
    esac
    : > "$2"
    if ! _url_ok "${next%/}" || [[ $(_url_host "$next") != "$host" ]]; then
      next=$(LC_ALL=C; printf '%s' "${next//[^[:print:]]/?}")
      echo "Redirect refused: ${next:0:200}"
      echo "Only https addresses on $host are followed. For another host, enter its https address as the portal."
      return 47
    fi
    url=$next
  done
  echo "Too many redirects"
  return 47
}
_url_host() { local u=${1#*://}; u=${u%%/*}; u=${u%%:*}; printf '%s' "${u,,}"; }
# Download base URL of a portal: https://host[:port][/path], nothing else (no
# user name, no query, no "..", no characters that mean something elsewhere).
_url_ok() {
  local LC_ALL=C
  [[ $1 =~ ^https://[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?(:[0-9]{1,5})?(/[A-Za-z0-9._~+-]+)*$ && $1/ != */../* && $1/ != */./* ]]
}

##############  DOWNLOAD HELPER  ##############
_ui_human() { numfmt --to=iec "$1" 2>/dev/null || echo "${1}B"; }
_ui_progress() {   # pct [width]
  local p=$1 w=${2:-24} f a b
  f=$(( p * w / 100 ))
  printf -v a '%*s' "$f" ''; printf -v b '%*s' "$(( w - f ))" ''
  printf '%s%s%s%s%s' "$CYAN" "${a// /$S_FULL}" "$GRAY" "${b// /$S_EMPTY}" "$RESET"
}
_remote_size() {   # url -> bytes, 0 = unknown
  _fetch curl -sIL --max-time 20 "$1" 2>/dev/null \
    | awk 'tolower($1) ~ /^http\// {ok = ($2 == 200)} tolower($1) ~ /^content-length:/ && ok {v=$2} END {print int(v)}' | tr -d '\r'
}
# Says why a server was refused, if it was for its certificate. Exit codes of curl:
# 60, 77 = not trusted; 51 = for another host name (before 7.62, later that is 60 too).
_cert_hint() {   # exit code
  [[ $1 == 51 || $1 == 60 || $1 == 77 ]] || return 0
  error "The certificate of the server is not trusted, so nothing was downloaded"
  if [[ $1 == 51 ]]; then
    ui_line "It was made for another host name than the one that was asked for. Check the"
    ui_line "address of the portal, and whether a proxy answers in its place."
    return 0
  fi
  ui_line "Private CA? Add it to the trust store of the system (update-ca-certificates or"
  ui_line "update-ca-trust). CURL_CA_BUNDLE, SSL_CERT_FILE and ~/.curlrc are ignored."
  ui_line "The certificate must also be valid now and made for the host name that was asked for."
}
# validated download: rc + size vs Content-Length, atomic (.tmp -> move)
# 3.0.0: Vite-style progress line  ◒  label  ████████░░░░  45%  120M / 260M  12s
download() {
  local url=$1 dest=$2 label=${3:-Downloading} expected got rc pid t0 pct i=0 wget=0
  expected=$(_remote_size "$url")
  if command -v curl >/dev/null 2>&1; then
    _fetch curl -fsL --retry 3 --connect-timeout 15 -o "$dest.tmp" "$url" & pid=$!
  else
    _fetch wget -q -O "$dest.tmp" "$url" & pid=$!; wget=1
  fi
  BG_PID=$pid
  t0=$SECONDS
  ui_bar
  ui_cursor_hide
  while kill -0 "$pid" 2>/dev/null; do
    if (( UI_TTY )); then
      got=$(stat -c%s "$dest.tmp" 2>/dev/null || echo 0)
      if [[ ${expected:-0} -gt 0 ]]; then
        pct=$(( got * 100 / expected )); (( pct > 100 )) && pct=100
        printf '\r\033[K%s%s%s  %s  %s %3d%%  %s%s / %s  %ds%s' "$MAGENTA" "${S_SPIN[i++ % ${#S_SPIN[@]}]}" "$RESET" \
          "$label" "$(_ui_progress "$pct")" "$pct" "$DIM" "$(_ui_human "$got")" "$(_ui_human "$expected")" "$((SECONDS-t0))" "$RESET"
      else
        printf '\r\033[K%s%s%s  %s  %s%s  %ds%s' "$MAGENTA" "${S_SPIN[i++ % ${#S_SPIN[@]}]}" "$RESET" \
          "$label" "$DIM" "$(_ui_human "$got")" "$((SECONDS-t0))" "$RESET"
      fi
    fi
    sleep 0.25
  done
  wait "$pid"; rc=$?; BG_PID=''
  (( UI_TTY )) && printf '\r\033[K'
  ui_cursor_show
  got=$(stat -c%s "$dest.tmp" 2>/dev/null || echo 0)
  # an empty file: wget2 (Fedora) ends with 0 when it does not follow a redirect
  if [[ $rc -ne 0 || $got -eq 0 || ( ${expected:-0} -gt 0 && $got -ne $expected ) ]]; then
    rm -f "$dest.tmp"
    printf '%s%s%s  %s %sfailed (exit %d, %s of %s)%s\n' "$RED" "$S_ERR" "$RESET" "$label" "$DIM" "$rc" \
      "$(_ui_human "$got")" "$(_ui_human "${expected:-0}")" "$RESET"
    (( wget && rc == 5 )) && rc=60   # wget: bad certificate
    _cert_hint "$rc"
    return 1
  fi
  mv -f "$dest.tmp" "$dest"
  chmod +x "$dest"
  printf '%s%s%s  %s %s%s %s %ds%s\n' "$GREEN" "$S_DONE" "$RESET" "$label" "$DIM" "$(_ui_human "$got")" "$S_DOT" "$((SECONDS-t0))" "$RESET"
  return 0
}

###############  INSTALL AGENT  ################
# 3.1.0: install is split into two phases that share the I_* globals:
#   install_prepare — installer source (local file or portal download),
#                     token, component, debug flag
#   install_run     — execute the .bin, verify, clean up
# Reinstall runs prepare BEFORE removing the old agent, so a cancel or a
# failed download never leaves the host without an agent.
I_LOG='' I_LOG_ROOT='' I_LOG_POS=0 I_BIN='' I_RUN='' I_PID='' I_RAIN='' I_TOKEN='' I_COMP_ARG='' I_DBG_ARG='' I_FROM_LOCAL=0
REINSTALL=0
UNINSTALLER=/usr/lib/Acronis/BackupAndRecovery/uninstall/uninstall

# I_BIN = the installer file the user sees, never executed. I_RUN = what is
# executed: the copy or the download in the private folder.
drop_run_copy() { [[ -n $I_RUN && $I_RUN != "$I_BIN" ]] && _drop_private "${I_RUN%/*}" "$I_PID"; I_RUN=''; return 0; }

# Is this an Acronis installer for Linux, and all of it? Checked on the private
# copy, before the first start and before a reinstall removes anything. The .bin
# is not an ELF file but a shell script of one block (BS bytes) with the program
# (ELF) behind it, and then the packages:
#   #!/bin/bash              let INSTALLER_SIZE=<bytes of the program>
#   let BS=4096              let INSTALLER_DATA_SIZE=<bytes of the packages>
#   INSTALLER_MD5="..."      MPLATFORM="x86_64"
# The script itself only logs a wrong MD5 and goes on. This finds a web page, a
# cut or damaged file and the wrong CPU. It does not prove who made the file.
# INSTALLER_DATA_MD5 is not used: which bytes it covers is not known.
_magic() { od -An -tx1 -N4 | tr -d ' \n'; }   # 7f454c46 = ELF
_installer_ok() {   # file
  local LC_ALL=C f=$1 h l size inst='' data='' bs='' md5='' plat='' need sum
  size=$(stat -c%s -- "$f" 2>/dev/null) || { _no "it cannot be read"; return 1; }
  (( size > 0 )) || { _no "the file is empty"; return 1; }
  (( size >= 1048576 )) || { _no "it is too small for an installer ($size bytes)"; return 1; }
  [[ $(head -c 2 -- "$f" | od -An -tx1 | tr -d ' \n') == 2321 ]] \
    || { _no "it is not an Acronis installer for Linux (wrong file type)"; return 1; }
  h=$(head -c 4096 -- "$f" | tr -d '\0')
  while IFS= read -r l; do
    if   [[ -z $inst && $l =~ ^(let\ )?INSTALLER_SIZE=([1-9][0-9]{0,11})$ ]];      then inst=${BASH_REMATCH[2]}
    elif [[ -z $data && $l =~ ^(let\ )?INSTALLER_DATA_SIZE=([0-9]{1,12})$ ]];      then data=$(( 10#${BASH_REMATCH[2]} ))
    elif [[ -z $bs && $l =~ ^(let\ )?BS=([1-9][0-9]{2,6})$ ]];                     then bs=${BASH_REMATCH[2]}
    elif [[ -z $md5 && $l =~ ^INSTALLER_MD5=\"?([0-9a-f]{32})\"?$ ]];              then md5=${BASH_REMATCH[1]}
    elif [[ -z $plat && $l =~ ^MPLATFORM=\"?([A-Za-z0-9_]+)\"?$ ]];                then plat=${BASH_REMATCH[1]}
    fi
  done <<< "$h"
  [[ -n $inst && -n $data && -n $bs ]] \
    || { _no "it is not an Acronis installer for Linux (unknown format)"; return 1; }
  need=$(( bs + (inst + bs - 1) / bs * bs + data ))   # the real file is a few KB longer
  (( size >= need )) || { _no "it is not complete: $size of at least $need bytes"; return 1; }
  [[ $(tail -c "+$((bs + 1))" -- "$f" 2>/dev/null | _magic) == 7f454c46 ]] \
    || { _no "it is damaged (no program inside)"; return 1; }
  # the same comparison as in the script, which would end the install with it
  if [[ -n $plat && $h == *"X\"\$MPLATFORM\" != X\"\$PLATFORM\""* && $plat != "$(uname -m)" ]]; then
    _no "it is for $plat, this machine is $(uname -m)"; return 1
  fi
  if [[ -n $md5 ]]; then
    sum=$(tail -c "+$((bs + 1))" -- "$f" 2>/dev/null | head -c "$inst" | md5sum 2>/dev/null); sum=${sum%% *}
    # no result: md5sum may be blocked (FIPS)
    [[ ${#sum} != 32 || $sum == "$md5" ]] || { _no "it is damaged (wrong MD5 of the program inside)"; return 1; }
  fi
  return 0
}
_bin_refused() {   # name
  error "Not a usable installer: $1"
  ui_line "reason: $TRUST_WHY"
  log_msg "ERROR: installer refused: $TRUST_WHY"
  audit "install: refused $1 ($TRUST_WHY)"
}

# The install log is written to I_LOG_ROOT in /var/log, which only root can read.
# I_LOG in the output folder is the copy for the user: _sync_log adds what is new.
# head comes first: it stops at n by itself. The other way round it ends before
# tail when the log grows meanwhile, tail then fails, and the part that was
# already added is added again the next time.
_sync_log() {
  local n
  [[ -n $I_LOG ]] || return 0
  n=$(stat -c%s -- "$I_LOG_ROOT" 2>/dev/null) || return 0
  (( n > I_LOG_POS )) || return 0
  head -c "$n" -- "$I_LOG_ROOT" | tail -c "+$((I_LOG_POS + 1))" | _append "${I_LOG##*/}" || return 1
  I_LOG_POS=$n
}
log_msg() { [[ -n $I_LOG ]] && { echo -e "[$(date '+%F %T')] $*" >> "$I_LOG_ROOT"; _sync_log; }; return 0; }

# grep -E pattern of the Linux installer that matches this CPU (2.4.3)
arch_pattern() {
  case "$(uname -m)" in
    x86_64|amd64)  echo 'ForLinux_x86_64\.bin$' ;;
    i[3-6]86|x86)  echo 'ForLinux_x86\.bin$' ;;
    aarch64|arm64) echo 'ForLinux_arm64?\.bin$' ;;
    *)             echo '' ;;
  esac
}

# 3.1.0: agent installers already on this machine — ~/acronis-installer,
# and the directory the script was started from. Never /tmp: any local user can
# write there. Newest first, each folder once; tiny/partial
# files (< 1 MB) are ignored. The caller checks every hit (_trusted_file).
find_local_installers() {
  local d r seen='|'
  for d in "$OUT_DIR" "$PWD"; do
    [[ -n $d && -d $d ]] || continue
    r=$(readlink -f -- "$d")
    [[ $seen == *"|$r|"* ]] && continue
    seen+="$r|"
    find "${d%/}/" -maxdepth 1 \( -type f -size +1M -o -type l \) -iname '*AgentFor*Linux*.bin' -printf '%T@ %p\n' 2>/dev/null
  done | sort -rn | cut -d' ' -f2-
}

# only printable ASCII?
_token_ok() { local LC_ALL=C; [[ $1 != *[^[:print:]]* ]]; }
install_prepare() {
  I_LOG="$OUT_DIR/acronis-install-$(hostname)-$(date +%F-%H-%M).log"
  I_LOG_ROOT="/var/log/$(basename -- "$I_LOG" .log)-$$.log"
  ( umask 077; : >> "$I_LOG_ROOT" )
  I_LOG_POS=$(stat -c%s -- "$I_LOG_ROOT" 2>/dev/null) || I_LOG_POS=0
  drop_run_copy
  I_BIN='' I_RAIN='' I_TOKEN='' I_COMP_ARG='' I_DBG_ARG='' I_FROM_LOCAL=0
  # no TMP_DIR anymore: root made a folder at any path the user named in it
  out_dir >/dev/null   # makes the folder again if it was deleted meanwhile
  STEP_N=0; STEP_TOTAL=0
  { echo "[$(date '+%F %T')] install started on $(hostname)" >> "/var/log/acronis-install-$(hostname)-$(date +%F).log"; } 2>/dev/null || true
  log_msg "=== Acronis Agent $( (( REINSTALL )) && echo Reinstall || echo Installation ) Started (mode $MODE) ==="
  info "Install log: ${DIM}$I_LOG${RESET}"

  local f sel pat sticky=0
  local -a locals=() found=()

  # 1. installer source (3.1.0): local file or portal download
  step "Installer source"
  if [[ $MODE == cli ]]; then
    if [[ -n ${ACRONIS_BIN:-} ]]; then
      [[ -f $ACRONIS_BIN ]] || { error "ACRONIS_BIN not found: $ACRONIS_BIN"; log_msg "ERROR: ACRONIS_BIN missing"; return 1; }
      I_BIN=$ACRONIS_BIN; [[ $I_BIN == /* ]] || I_BIN=$PWD/$I_BIN
      sticky=1   # named by the admin: a root-owned file in /tmp is fine
      info "Local installer (ACRONIS_BIN): $I_BIN"
    else
      info "Download from the portal ${DIM}(ACRONIS_BIN=/path/file.bin uses a local installer)${RESET}"
    fi
  else
    mapfile -t found < <(find_local_installers)
    local -a userown=()
    local rejected=0 def
    for f in ${found[@]+"${found[@]}"}; do
      if _trusted_file "$f"; then
        if [[ $TRUST_UID == 0 ]]; then locals+=("$f"); else userown+=("$f"); fi
        continue
      fi
      rejected=$(( rejected + 1 ))
      warn "Installer ignored: $(printf '%q' "$f")"
      ui_line "${DIM}reason: $TRUST_WHY${RESET}"
      log_msg "Installer ignored: $f ($TRUST_WHY)"
    done
    (( rejected )) && trust_hint
    # preselected: the newest root-owned file, else the download — never a
    # file of the sudo user
    def=0; (( ${#locals[@]} == 0 )) && def=${#userown[@]}
    locals+=(${userown[@]+"${userown[@]}"})
    if (( ${#locals[@]} > 0 )); then
      local -a sopts=()
      for f in "${locals[@]}"; do
        sopts+=("|$(basename "$f")|$([[ $(stat -c%u "$f") == 0 ]] || echo "not owned by root, asks first ${S_DOT} ")$(_ui_human "$(stat -c%s "$f")") ${S_DOT} $(date -r "$f" '+%d %b %Y %H:%M') ${S_DOT} $(dirname "$f")")
      done
      sopts+=("|Download from portal|choose portal + version, fetch a fresh installer")
      ui_select sel "Found ${#locals[@]} installer(s) on this machine — use one?" "$def" "${sopts[@]}" \
        || { warn "Install cancelled"; return 1; }
      (( sel < ${#locals[@]} )) && I_BIN=${locals[$sel]}
    else
      ui_line "${DIM}no usable installer in $OUT_DIR or $PWD — downloading from the portal${RESET}"
    fi
  fi

  if [[ -n $I_BIN ]]; then
    # ---- local installer: no portal, no download ----------------------
    I_FROM_LOCAL=1
    STEP_TOTAL=$(( 5 + REINSTALL ))   # source, token, components, [remove], install, cleanup
    pat=$(arch_pattern)
    if [[ -n $pat ]] && ! basename "$I_BIN" | grep -qiE "$pat"; then
      warn "$(basename "$I_BIN") does not look like the installer for $(uname -m)"
      if [[ $MODE != cli ]]; then
        local anyway
        ui_confirm anyway "Use it anyway?" n
        [[ $anyway == y ]] || { warn "Install cancelled"; return 1; }
      fi
    fi
    local who=ask trc; [[ $MODE == cli ]] && who=root
    _trusted_copy "$I_BIN" "$who" I_RUN "$sticky"; trc=$?
    if (( trc == 2 )); then
      warn "Install cancelled — the file was not run"; audit "install: not confirmed $I_BIN"; return 1
    elif (( trc != 0 )); then
      error "Installer refused: $I_BIN"
      ui_line "reason: $TRUST_WHY"
      trust_hint
      log_msg "ERROR: installer refused: $TRUST_WHY"
      audit "install: refused $I_BIN ($TRUST_WHY)"
      return 1
    fi
    [[ -x $I_RUN ]] || { error "Cannot run programs from /var/lib (mounted noexec?)"; return 1; }
    _installer_ok "$I_RUN" || { _bin_refused "$I_BIN"; return 1; }
    success "Using local installer: $(basename "$I_BIN") ${DIM}($(_ui_human "$(stat -c%s "$I_BIN")"))${RESET}"
    log_msg "Installer: local $I_BIN"
    audit "install: local installer $I_BIN"
  else
    # ---- download from portal ------------------------------------------
    STEP_TOTAL=$(( 9 + REINSTALL ))   # source, portal, version, files, arch, token, components, [remove], install, cleanup
    local DL
    step "Portal"
    if [[ $MODE == cli ]]; then
      local p_in=${ACRONIS_PORTAL:-1}
      if [[ $p_in =~ ^[0-9]+$ ]] && (( p_in >= 1 && p_in <= ${#PORTALS[@]} )); then
        IFS='|' read -r _ DL I_RAIN <<< "${PORTALS[$((p_in-1))]}"
      elif _url_ok "${p_in%/}"; then
        DL=${p_in%/}
        I_RAIN=${ACRONIS_RAIN:-}; I_RAIN=${I_RAIN%/}   # 3.0.0: was unbound under set -u
      else
        error "ACRONIS_PORTAL must be a preset number (1) or a full https:// URL"; log_msg "ERROR: bad ACRONIS_PORTAL"; return 1
      fi
      info "Portal: $DL${I_RAIN:+ (reg: $I_RAIN)}"
    else
      local -a popts=()
      local p
      for p in "${PORTALS[@]}"; do popts+=("|${p%%|*}|preset"); done
      popts+=("|Custom portal|enter your own download base URL")
      ui_select sel "Which portal?" 0 "${popts[@]}" || { warn "Install cancelled"; return 1; }
      if (( sel < ${#PORTALS[@]} )); then
        IFS='|' read -r _ DL I_RAIN <<< "${PORTALS[$sel]}"
      else
        while :; do
          ui_text DL "Download base URL" "" 1 "e.g. https://portal.example.com/download/u/baas/4.0" \
            || { warn "Install cancelled"; return 1; }
          _url_ok "${DL%/}" && break
          warn "Use only https://<host>[:port]/<path>, letters, digits and . _ ~ + - (http is not safe: root runs the download)"
        done
        ui_text I_RAIN "Registration server override (-C)" "" 0 "Enter = use the .bin built-in" \
          || { warn "Install cancelled"; return 1; }
        I_RAIN=${I_RAIN%/}
      fi
    fi
    DL=${DL%/}
    log_msg "Portal: $DL${I_RAIN:+ (reg: $I_RAIN)}"
    audit "portal[$MODE]: $DL reg=${I_RAIN:-bin-default}"

    # version
    step "Version"
    local page tmpf; tmpf=$(mktemp); CLEANUP_FILES+=("$tmpf")
    run_bg "Fetching versions from $DL" fetch_page "$DL/" "$tmpf" \
      || { _cert_hint $?; error "Cannot reach $DL"; log_msg "ERROR: cannot reach $DL"; return 1; }
    page=$(<"$tmpf")
    local -a vers=()
    mapfile -t vers < <(grep -oP 'href="\K[0-9]{1,9}\.[0-9]{1,9}\.[0-9]{1,9}(?=/")' <<<"$page" | sort -uVr)
    [[ ${#vers[@]} -eq 0 ]] && { error "No version found on $DL"; return 1; }

    local DL_VERSION i
    if [[ $MODE == cli ]]; then
      local want=${ACRONIS_VERSION:-latest} v
      if [[ $want == latest ]]; then
        DL_VERSION=${vers[0]}
      else
        DL_VERSION=""
        for v in "${vers[@]}"; do [[ $v == "$want" ]] && DL_VERSION=$v; done
        [[ -z $DL_VERSION ]] && { error "Version $want not found on portal (available: ${vers[*]})"; log_msg "ERROR: version not found"; return 1; }
      fi
      info "Version: $DL_VERSION"
    else
      local -a vopts=()
      for i in "${!vers[@]}"; do
        if (( i == 0 )); then vopts+=("|${vers[$i]}|latest"); else vopts+=("|${vers[$i]}|"); fi
      done
      ui_select sel "Which agent version?" 0 "${vopts[@]}" || { warn "Install cancelled"; return 1; }
      DL_VERSION=${vers[$sel]}
    fi
    log_msg "Version: $DL_VERSION"

    # installer list
    step "Installer files"
    local BASE_URL="$DL/$DL_VERSION"
    run_bg "Scanning installers" fetch_page "$BASE_URL/" "$tmpf" \
      || { _cert_hint $?; error "Cannot reach $BASE_URL"; log_msg "ERROR: cannot reach $BASE_URL"; return 1; }
    page=$(<"$tmpf")
    local -a installers=()
    # plain file names only: no path, no other host, nothing for the terminal
    mapfile -t installers < <(LC_ALL=C grep -oP 'href="\K[A-Za-z0-9][A-Za-z0-9._+-]{0,199}\.(bin|exe|dmg|spk)(?=")' <<<"$page" | sort -uV)
    [[ ${#installers[@]} -eq 0 ]] && { error "No installer found"; return 1; }

    # architecture auto-select (2.4.3)
    step "Architecture match"
    local arch match=""; arch=$(uname -m)
    local -a matches=() iopts=()
    pat=$(arch_pattern)
    [[ -n $pat ]] && mapfile -t matches < <(printf '%s\n' "${installers[@]}" | grep -iE "$pat" || true)

    if [[ ${#matches[@]} -eq 1 ]]; then
      match=${matches[0]}
      success "Auto-selected for $(uname -s) $arch: $match"
    elif [[ ${#matches[@]} -gt 1 ]]; then
      if [[ $MODE == cli ]]; then
        match=${matches[0]}
        warn "Multiple installers for $arch — cli mode takes the first: $match"
      else
        for i in "${matches[@]}"; do iopts+=("|$i|"); done
        ui_select sel "Several installers match $arch — pick one" 0 "${iopts[@]}" || { warn "Install cancelled"; return 1; }
        match=${matches[$sel]}
      fi
    else
      if [[ $MODE == cli ]]; then
        error "No installer for arch '$arch' on this portal — cannot continue headless"
        log_msg "ERROR: no installer for arch $arch (cli)"
        return 1
      fi
      warn "No automatic match for arch '$arch' — manual selection (${#installers[@]} files)"
      local keyword
      local -a filtered=("${installers[@]}")
      ui_text keyword "Filter keyword" "" 0 "Enter = show all" || { warn "Install cancelled"; return 1; }
      if [[ -n $keyword ]]; then
        mapfile -t filtered < <(printf '%s\n' "${installers[@]}" | grep -iF -- "$keyword" || true)
        [[ ${#filtered[@]} -eq 0 ]] && { warn "Nothing matches '$keyword' — showing all"; filtered=("${installers[@]}"); }
      fi
      for i in "${filtered[@]}"; do iopts+=("|$i|"); done
      ui_select sel "Which installer?" 0 "${iopts[@]}" || { warn "Install cancelled"; return 1; }
      match=${filtered[$sel]}
    fi
    log_msg "Installer: $match"

    [[ $DL != https://${PORTAL_HOST}* ]] && \
      info "Make sure the token was issued by THIS portal's console — tokens do not transfer between portals."

    # download (validated) straight into a private folder: that file is what
    # gets executed. The output folder only gets a copy, for reuse.
    local pd size name=${match##*/}
    size=$(_remote_size "$BASE_URL/$match")
    [[ $size =~ ^[1-9][0-9]*$ ]] || size=1300000000   # unknown: like the current agent
    if ! _room "$size" 256 || ! _private_dir pd; then
      error "Download not started: $TRUST_WHY"; log_msg "ERROR: download not started: $TRUST_WHY"; return 1
    fi
    I_RUN=$pd/$name
    : > "$I_RUN"; chmod 700 "$I_RUN"
    [[ -x $I_RUN ]] || { error "Cannot run programs from /var/lib (mounted noexec?)"; return 1; }
    log_msg "Downloading $BASE_URL/$match -> $I_RUN"
    if download "$BASE_URL/$match" "$I_RUN" "Downloading $name"; then
      chmod 700 "$I_RUN"
      COPY_SIZE=$(stat -c%s "$I_RUN")
      ui_line "${DIM}calculating SHA-256 ...${RESET}"
      COPY_SHA=$(sha256sum < "$I_RUN"); COPY_SHA=${COPY_SHA%% *}
      log_msg "Download completed ($COPY_SIZE bytes, SHA-256 $COPY_SHA)"
      _installer_ok "$I_RUN" || { _bin_refused "$name"; return 1; }
      I_BIN=$OUT_DIR/$name
      _publish "$I_RUN" "$name" "$OUT_DIR" root || log_msg "No copy of the installer in $OUT_DIR"
    else
      error "Download failed (network / 404 / size mismatch)"
      log_msg "Download failed"
      return 1
    fi
  fi

  # token (2.9.0 cli: ACRONIS_TOKEN). 3.1.0: optional on reinstall — the
  # kept config still holds the machine's registration.
  step "Registration token"
  if [[ $MODE == cli ]]; then
    I_TOKEN=${ACRONIS_TOKEN:-}; unset ACRONIS_TOKEN
    [[ -z $I_TOKEN ]] && { error "ACRONIS_TOKEN required in cli mode"; log_msg "ERROR: no token"; return 1; }
    info "Token: from ACRONIS_TOKEN (hidden)"
  elif (( REINSTALL )); then
    ui_password I_TOKEN "Registration token (optional)" 0 "Enter = keep the existing registration ${S_DOT} input hidden" \
      || { warn "Reinstall cancelled"; return 1; }
  else
    ui_password I_TOKEN "Registration token" 1 "input hidden ${S_DOT} paste and press Enter" \
      || { warn "Install cancelled"; return 1; }
  fi
  # e.g. an Esc byte: must not get to the installer, least of all after a
  # reinstall has removed the agent
  if ! _token_ok "$I_TOKEN"; then
    I_TOKEN=''
    error "The registration token holds characters that cannot be part of it (control or non-ASCII characters)"
    ui_line "Nothing was changed. Copy it again from the portal: XXXX-XXXX-XXXX."
    log_msg "ERROR: bad characters in the token"
    return 1
  fi
  log_msg "Token: $([[ -n $I_TOKEN ]] && echo 'provided (hidden)' || echo 'none - keep existing registration')"

  # components (P2, v2.6.0) — from the .bin itself; manual mode: wizard does it
  step "Components"
  local -a comps=()
  local c
  if [[ $MODE == manual ]]; then
    ui_line "${DIM}skipped — the Acronis wizard shows its own component checklist${RESET}"
  else
    # to a file, not through a pipe: a signal must find the program (BG_PID)
    _vendor_exec --components-list > "${I_RUN%/*}/.components" 2>/dev/null & BG_PID=$!
    wait "$BG_PID"; BG_PID=''
    mapfile -t comps < <(grep -viE 'trueimage|permission denied' "${I_RUN%/*}/.components")
    rm -f -- "${I_RUN%/*}/.components"
  fi
  if [[ ${#comps[@]} -gt 0 ]]; then
    if [[ $MODE == cli ]]; then
      if [[ -n ${ACRONIS_COMPONENT:-} ]]; then
        local cfound=""
        for c in "${comps[@]}"; do [[ $c == "$ACRONIS_COMPONENT" ]] && cfound=$c; done
        [[ -z $cfound ]] && { error "ACRONIS_COMPONENT '$ACRONIS_COMPONENT' not in installer (available: ${comps[*]})"; log_msg "ERROR: bad component"; return 1; }
        I_COMP_ARG="--id=$cfound"
        info "Component: $cfound"
      else
        info "Component: standard agent"
      fi
    else
      local -a copts=("|Standard agent|BackupAndRecovery ${S_DOT} recommended")
      for c in "${comps[@]}"; do copts+=("|$c|"); done
      ui_select sel "Which component?" 0 "${copts[@]}" || { warn "Install cancelled"; return 1; }
      (( sel > 0 )) && I_COMP_ARG="--id=${comps[$((sel-1))]}"
    fi
    log_msg "Component: ${I_COMP_ARG:-standard}"
  elif [[ $MODE != manual ]]; then
    ui_line "${DIM}components-list unavailable — standard agent install${RESET}"
    if (( REINSTALL )); then
      # the first real start of the new installer gave nothing: maybe it cannot run here
      local go
      warn "The new installer did not answer a test start. It may not run on this machine."
      ui_confirm go "Remove the current agent and try anyway?" n
      [[ $go == y ]] || { warn "Reinstall cancelled"; return 1; }
    fi
  fi

  # P3: optional verbose debug log (cli: ACRONIS_DEBUG=1)
  local dbg
  if [[ $MODE == cli ]]; then
    [[ ${ACRONIS_DEBUG:-0} == 1 ]] && { I_DBG_ARG="-d"; info "Installer debug log: on"; }
  else
    ui_confirm dbg "Enable installer verbose debug log?" n || { warn "Install cancelled"; return 1; }
    [[ $dbg == y ]] && I_DBG_ARG="-d"
  fi
  log_msg "Debug: ${I_DBG_ARG:-off}"
  return 0
}

# After a run, for troubleshooting: what the vendor log got during this run
# (last 10 MB) and small text files left in the private tmp. Copies without tokens, as data.
VLOG=/var/log/trueimage-setup.log VLOG_POS=0
_vlog_mark() { VLOG_POS=$(stat -c%s "$VLOG" 2>/dev/null) || VLOG_POS=0; }
_save_run_files() {
  local w=${I_RUN%/*} f n s c=0; s=$(hostname)-$(date +%F-%H%M%S)-$$
  n=$(stat -c%s "$VLOG" 2>/dev/null) || n=0
  (( n < VLOG_POS )) && VLOG_POS=0   # rotated
  if (( n > VLOG_POS )); then
    tail -c "+$((VLOG_POS + 1))" "$VLOG" | tail -c 10485760 | _redact > "$w/.out" && _publish "$w/.out" "trueimage-setup-$s.log"
  fi
  while IFS= read -r -d '' f; do
    (( c++ < 20 )) || break   # not head -z: CentOS 7 does not have it
    n=${f##*/}; _redact < "$f" > "$w/.out" && _publish "$w/.out" "installer-tmp-$s-${n//[^A-Za-z0-9._-]/_}"
  done < <(find "$w/tmp" -xdev -type f -size -20480k \( -name '*.log' -o -name '*.txt' -o -name '*.xml' \) \
             ! -iname '*token*' ! -iname '*optfile*' ! -iname '*passw*' ! -iname '*credential*' -print0 2>/dev/null)
  rm -f -- "$w/.out"
}

install_run() {
  step "Install"
  export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a

  local -a args=()
  [[ $MODE != manual ]] && args+=(-a)   # 2.9.1: manual = Acronis' own wizard

  # P1 (v2.6.0): token in a mode-600 options-file, never on the command line
  # (invisible in `ps`). Shredded after; registered for the EXIT trap so a
  # Ctrl-C mid-install does not leave it on disk. umask restored at once.
  local OPTFILE="${I_RUN%/*}/.token-optfile" old_umask
  if [[ -n $I_TOKEN || -n $I_RAIN ]]; then
    old_umask=$(umask)
    umask 077
    { [[ -n $I_TOKEN ]] && printf -- "--token=%s\n" "$I_TOKEN"
      [[ -n $I_RAIN ]]  && printf -- "--rain=%s\n" "$I_RAIN"
    } > "$OPTFILE"
    umask "$old_umask"
    chmod 600 "$OPTFILE"
    CLEANUP_FILES+=("$OPTFILE")
    args+=(--options-file="$OPTFILE")
  fi
  I_SECRET=$I_TOKEN   # to keep it out of the logs
  I_TOKEN=''

  # P3 (v2.6.0): installer temp files stay in our dir, not /var/tmp. The
  # packages in it are installed as root, so it is in the private folder.
  args+=(--tmp-dir="${I_RUN%/*}/tmp")
  [[ -n $I_COMP_ARG ]] && args+=("$I_COMP_ARG")
  [[ -n $I_DBG_ARG ]]  && args+=("$I_DBG_ARG")

  local rc
  _vlog_mark
  if [[ $MODE == manual ]]; then
    # 2.9.2: the installer's TUI wizard needs a REAL terminal (no pipe)
    info "Starting the Acronis setup wizard ..."
    _vendor_tty "${args[@]}"
    rc=$?
  else
    info "Installer output shown live. APT prereq phase may take 10-30 min — do not Ctrl-C: it stops the installer halfway."
    # the log ignores the signals: it ends when the installer has ended. PIPE:
    # with "| tee file", Ctrl-C ends that tee as well
    _vendor_exec "${args[@]}" > >(trap '' INT TERM HUP PIPE; _redact | tee -a "$I_LOG_ROOT" | ui_pipe 2>/dev/null) 2>&1 &
    I_PID=$!
    local pid=$I_PID t0=$SECONDS last=$SECONDS el
    # poll every 1s, heartbeat line every 30s
    while kill -0 "$pid" 2>/dev/null; do
      sleep 1
      if (( SECONDS - last >= 30 )) && kill -0 "$pid" 2>/dev/null; then
        last=$SECONDS; el=$((SECONDS-t0)); _sync_log
        _ui_sym "$MAGENTA" "${S_SPIN[0]}" "installer running ${DIM}$((el/60))m$((el%60))s (APT phase can take 10-30 min)${RESET}"
      fi
    done
    wait "$pid"
    rc=$?
    sleep 0.3   # let the output pipe drain before the verdict
    _sync_log || warn "The install log could not be copied to $OUT_DIR"$'\n'"It is in $I_LOG_ROOT"
  fi
  I_PID=''
  if [[ -f $OPTFILE ]]; then
    if command -v shred >/dev/null 2>&1; then shred -u "$OPTFILE" 2>/dev/null || rm -f "$OPTFILE"; else rm -f "$OPTFILE"; fi
  fi
  _save_run_files
  I_SECRET=''
  drop_run_copy

  # 3.1.2: verification block + ONE final verdict as the last line
  local what=Install mms_up=0 ver
  (( REINSTALL )) && what=Reinstall
  if [[ $rc -ne 0 ]]; then
    log_msg "Installation failed (exit $rc)"
    ui_section "Verification"
    ui_line "${RED}${S_CROSS}${RESET} installer exit code $rc"
    error "${BOLD}$what FAILED${RESET} (installer exit $rc) — see the output above"
    ui_line "${DIM}full log: $I_LOG${RESET}"
    return "$rc"
  fi
  log_msg "Installation completed successfully"
  sleep 5   # give acronis_mms a moment to come up
  systemctl is-active --quiet acronis_mms 2>/dev/null && mms_up=1
  ver=$(agent_version)
  log_msg "acronis_mms active: $mms_up, version: ${ver:-unknown}"
  ui_section "Verification"
  ui_line "${GREEN}${S_CHECK}${RESET} installer exit code 0"
  if (( mms_up )); then
    ui_line "${GREEN}${S_CHECK}${RESET} acronis_mms service active"
  else
    ui_line "${YELLOW}${S_OFF}${RESET} acronis_mms not active yet ${DIM}(check: systemctl status acronis_mms)${RESET}"
  fi
  if [[ -n $ver ]]; then
    ui_line "${GREEN}${S_CHECK}${RESET} agent version $ver"
  else
    ui_line "${YELLOW}${S_OFF}${RESET} agent version not readable"
  fi

  # cleanup: delete only THIS installer, never the folder
  # (it holds the install log + audit.log). cli: a downloaded .bin is
  # deleted unless ACRONIS_KEEP_BIN=1; a local ACRONIS_BIN is always kept.
  step "Cleanup"
  local del=n
  if [[ ! -e $I_BIN ]]; then
    :   # the copy of a download could not be made
  elif [[ $MODE == cli ]]; then
    (( I_FROM_LOCAL )) || [[ ${ACRONIS_KEEP_BIN:-0} == 1 ]] || del=y
  else
    ui_confirm del "Delete the installer file $(basename "$I_BIN")?" n
  fi
  if [[ ! -e $I_BIN ]]; then
    ui_line "${DIM}no installer file to clean up${RESET}"
  elif [[ $del == y ]]; then
    if _rm_item "$I_BIN"; then
      ui_line "${GREEN}${S_CHECK}${RESET} installer deleted"
      log_msg "Installer deleted"
    else
      warn "Could not remove $I_BIN"
      log_msg "Installer not deleted: $I_BIN"
    fi
  else
    ui_line "${DIM}installer kept: $I_BIN${RESET}"
    log_msg "Installer kept at $I_BIN"
  fi
  log_msg "=== Installation Finished ==="

  ui_bar
  if (( mms_up )); then
    if (( REINSTALL )); then
      success "${BOLD}Reinstall completed${RESET} — Acronis agent${ver:+ v$ver} is running again on $(hostname) (registration kept)"
    else
      success "${BOLD}Install completed${RESET} — Acronis agent${ver:+ v$ver} is running on $(hostname)"
    fi
  else
    warn "${BOLD}$what finished${RESET}, but acronis_mms is not active yet — a reboot may be required (kernel module)"
  fi
  ui_line "${DIM}log: $I_LOG${RESET}"
  return 0
}

install_agent() {
  local rc
  # before the download, not at the first question
  if [[ $MODE != cli ]] && ! _need_keys; then
    rc=1
  elif install_prepare; then
    install_run; rc=$?
  else
    drop_run_copy
    rc=1
  fi
  if [[ $MODE == gui ]]; then
    pause
  elif (( rc == 0 )); then
    ui_outro "${GREEN}Done.${RESET}"
  else
    ui_outro "${RED}Failed.${RESET} ${DIM}exit $rc${RESET}"   # 3.1.2: cli/manual closed the rail only on success
  fi
  return "$rc"
}

##############  UNINSTALL  ####################
# 3.1.0: one Yes/No confirmation, always a full purge (config, logs and
# registration removed). Keeping them is now the job of Reinstall agent.
uninstall_agent() {
  if [[ ! -x $UNINSTALLER ]]; then
    error "Uninstaller not found: $UNINSTALLER"
    warn "Is the agent installed? Check: dpkg -l | grep -i acronis"
    pause
    return 1
  fi

  _need_keys Uninstall || return 1
  warn "This removes the Acronis agent INCLUDING its config, logs and registration."
  ui_line "${DIM}Want to keep them and install again? Use Reinstall agent (e) instead.${RESET}"
  svc_table \
    aakore "Acronis Agent Core" \
    acronis_mms "Managed Machine Service" \
    acronis_schedule "Schedule Service" \
    acronis_kmod_service "Kernel Module Service"
  kmod_note

  local ok
  ui_confirm ok "Uninstall the agent?" n
  [[ $ok != y ]] && { info "Uninstall cancelled."; audit "uninstall: cancelled"; pause; return 0; }

  audit "uninstall: confirmed, starting (full purge)"
  run_bg "Uninstalling agent" "$UNINSTALLER" -a
  local rc=$?
  audit "uninstall: uninstaller exit code $rc"
  sleep 2

  # 3.1.2: explicit verification + final verdict (3.0.0 only showed the
  # spinner's ◇ line — users could not tell the uninstall had finished)
  local mms_up=0 leftovers=""
  systemctl is-active --quiet acronis_mms 2>/dev/null && mms_up=1
  [[ -x $UNINSTALLER ]] && leftovers="$UNINSTALLER"
  ui_section "Verification"
  if (( mms_up )); then
    ui_line "${RED}${S_OFF}${RESET} acronis_mms still active"
  else
    ui_line "${GREEN}${S_CHECK}${RESET} acronis_mms service stopped"
  fi
  if [[ -n $leftovers ]]; then
    ui_line "${YELLOW}${S_OFF}${RESET} agent files still present ${DIM}($leftovers)${RESET}"
  else
    ui_line "${GREEN}${S_CHECK}${RESET} agent files removed ${DIM}(/usr/lib/Acronis/BackupAndRecovery)${RESET}"
  fi

  if (( rc != 0 )); then
    error "Uninstall FAILED (uninstaller exit $rc) — the agent may be partly removed"
    audit "uninstall: FAILED rc=$rc"
  elif (( mms_up )) || [[ -n $leftovers ]]; then
    warn "Uninstall finished, but traces remain — a reboot may be required"
    audit "uninstall: finished with leftovers (mms_up=$mms_up)"
  else
    success "${BOLD}Uninstall completed${RESET} — the Acronis agent was removed from $(hostname)"
    ui_line "${DIM}Remember to delete this machine from the portal if it should not come back.${RESET}"
    audit "uninstall: completed"
  fi
  pause
  return "$rc"
}

##############  REINSTALL  ####################
# 3.1.0: remove the agent but KEEP config, logs & registration
# (uninstall --no-purge), then install again. The new installer is prepared
# (local file or download, options) BEFORE anything is removed.
reinstall_agent() {
  if [[ ! -x $UNINSTALLER ]]; then
    error "Agent not installed — nothing to reinstall"
    ui_line "${DIM}Use Install agent (i) for a fresh install.${RESET}"
    pause
    return 1
  fi

  _need_keys Reinstall || return 1
  info "Reinstall = remove the agent but KEEP config, logs & registration, then install again."
  ui_line "${DIM}The machine stays registered — a new registration token is optional.${RESET}"
  svc_table \
    aakore "Acronis Agent Core" \
    acronis_mms "Managed Machine Service" \
    acronis_schedule "Schedule Service" \
    acronis_kmod_service "Kernel Module Service"

  local ok rc
  ui_confirm ok "Reinstall the agent?" n
  [[ $ok != y ]] && { info "Reinstall cancelled."; audit "reinstall: cancelled"; pause; return 0; }
  audit "reinstall: confirmed"

  REINSTALL=1
  if ! install_prepare; then
    REINSTALL=0; I_TOKEN=''; drop_run_copy
    warn "Reinstall stopped — the current agent was not touched."
    audit "reinstall: aborted before uninstall"
    pause
    return 1
  fi

  # The questions can take long: without an installer the machine would end up
  # with no agent, so check the private copy again before removing anything.
  if [[ $I_RUN != "$I_BIN" ]] && ! _copy_intact "$I_RUN"; then
    REINSTALL=0; I_TOKEN=''; drop_run_copy
    error "The private copy of the installer is gone or has changed"
    warn "Reinstall stopped — the current agent was not touched. Run it again."
    audit "reinstall: aborted before uninstall (private copy gone or changed)"
    pause
    return 1
  fi

  if ! _room "$COPY_SIZE" 256 1; then
    REINSTALL=0; I_TOKEN=''; drop_run_copy
    error "Reinstall stopped: $TRUST_WHY"
    warn "The current agent was not touched."
    audit "reinstall: aborted before uninstall ($TRUST_WHY)"
    pause
    return 1
  fi

  step "Remove agent (keep config)"
  REINSTALL=2   # from here on the machine may have no agent
  run_bg "Uninstalling agent (--no-purge)" "$UNINSTALLER" -a --no-purge
  rc=$?
  audit "reinstall: uninstall --no-purge exit $rc"
  log_msg "Uninstall --no-purge exit $rc"
  if (( rc != 0 )); then
    REINSTALL=0; I_TOKEN=''; drop_run_copy
    error "Uninstall failed — reinstall aborted (check: systemctl status acronis_mms)"
    pause
    return "$rc"
  fi

  install_run; rc=$?
  REINSTALL=0
  if (( rc != 0 )); then
    warn "The agent is NOT installed right now. Config & registration are still on disk —"
    ui_line "run Install agent (i) again once the cause is fixed (log: $I_LOG)."
  fi
  audit "reinstall: finished, exit $rc"
  pause
  return "$rc"
}

##############  RE-REGISTER AGENT  ##########
# 3.3.0: re-register the installed agent to a portal / tenant with a
# registration token, WITHOUT reinstalling. Steps follow the official
# Acronis Cyber Protection documentation:
#   - Registering workloads by using a registration token (command line):
#     sudo "/usr/lib/Acronis/RegisterAgentTool/RegisterAgent" -o register \
#          -t cloud -a <service address> --token <registration token>
#     <service address> = the exact data center URL seen after logging in
#     to the portal (e.g. https://eu2.company.cloud); token = 12 characters
#     in three hyphen-separated segments.
#   - Generating a registration token: Devices > All devices > Add >
#     Registration token > Generate (per tenant, default lifetime 3 days;
#     a protection plan can be attached to the token).
#   - Unregistering workloads (command line): unregister without uninstall:
#     sudo "/usr/lib/Acronis/RegisterAgentTool/RegisterAgent" -o unregister
#   - KB 67492 ("failed to validate possible tenant change: no access to
#     tenant"): remove the device from the old tenant, then register again
#     — so this flow unregisters first, then registers.
# Note: RegisterAgent only accepts the token as an argument (no options
# file), so it is visible in `ps` for the few seconds the command runs.
REGISTER_TOOL=/usr/lib/Acronis/RegisterAgentTool/RegisterAgent

reregister_agent() {
  local addr tok ok rc sel unreg_ok=1 t0
  if [[ ! -x $REGISTER_TOOL ]]; then
    error "Registration tool not found — the agent is not installed"
    ui_line "${DIM}expected: $REGISTER_TOOL ${S_DOT} use Install agent (i) first${RESET}"
    pause; return 1
  fi

  _need_keys Re-register || return 1
  info "Re-register = remove this machine's registration, then register it again"
  ui_line "${DIM}with a new token. The agent is NOT reinstalled; backups made so far stay${RESET}"
  ui_line "${DIM}in the cloud storage.${RESET}"
  svc_table \
    aakore "Acronis Agent Core" \
    acronis_mms "Managed Machine Service"

  STEP_N=0; STEP_TOTAL=5

  # 1. service address (exact data center URL, per the Acronis docs)
  step "Portal (data center address)"
  ui_select sel "Register to which portal?" 0 \
    "|https://${PORTAL_HOST}|Datacomm preset" \
    "|Custom address|another data center URL" || { warn "Re-register cancelled — nothing changed."; pause; return 1; }
  if (( sel == 0 )); then
    addr="https://${PORTAL_HOST}"
  else
    while :; do
      ui_text addr "Data center address" "" 1 "the URL you see after logging in, e.g. https://eu2.company.cloud" \
        || { warn "Re-register cancelled — nothing changed."; pause; return 1; }
      addr=${addr%/}
      [[ $addr =~ ^https://[A-Za-z0-9.-]+(:[0-9]+)?$ ]] && break
      warn "Use only https://<host> — no path (e.g. https://eu2.company.cloud)"
    done
  fi
  addr=${addr%/}

  # 2. registration token: 12 characters, three hyphen-separated segments
  step "Registration token"
  ui_line "${DIM}portal: Devices > All devices > Add > Registration token > Generate${RESET}"
  ui_line "${DIM}(select the customer tenant first; default token lifetime is 3 days)${RESET}"
  while :; do
    ui_password tok "Registration token" 1 "format XXXX-XXXX-XXXX ${S_DOT} input hidden" \
      || { warn "Re-register cancelled — nothing changed."; pause; return 1; }
    tok=${tok//[[:space:]]/}
    [[ $tok =~ ^[A-Za-z0-9]{4}-[A-Za-z0-9]{4}-[A-Za-z0-9]{4}$ ]] && break
    warn "A registration token is 12 characters in three segments: XXXX-XXXX-XXXX"
  done

  # 3. confirm
  step "Confirm"
  ui_note "Re-register plan" \
    "1. unregister this machine from its current portal / tenant" \
    "2. register it to ${BOLD}$addr${RESET}" \
    "${DIM}between 1 and 2 the machine is not registered (no backups run)${RESET}"
  ui_confirm ok "Re-register this machine now?" n
  if [[ $ok != y ]]; then
    tok=''; info "Re-register cancelled — nothing changed."; audit "reregister: cancelled"; pause; return 0
  fi
  audit "reregister: confirmed, target=$addr"

  # 4. unregister (Acronis docs: RegisterAgent -o unregister)
  step "Unregister"
  if ! run_bg "Unregistering agent" "$REGISTER_TOOL" -o unregister; then
    unreg_ok=0
    warn "Unregister failed — the machine may not be registered at the moment."
    ui_confirm ok "Continue and register anyway?" y
    if [[ $ok != y ]]; then
      tok=''; error "Re-register stopped after a failed unregister"; audit "reregister: unregister failed, stopped"; pause; return 1
    fi
  fi

  # 5. register (Acronis docs: -o register -t cloud -a <address> --token <token>)
  step "Register"
  run_bg "Registering to $addr" "$REGISTER_TOOL" -o register -t cloud -a "$addr" --token "$tok"
  rc=$?
  tok=''
  sleep 3

  ui_section "Verification"
  if (( rc == 0 )); then
    ui_line "${GREEN}${S_CHECK}${RESET} RegisterAgent exit code 0"
  else
    ui_line "${RED}${S_CROSS}${RESET} RegisterAgent exit code $rc"
  fi
  if systemctl is-active --quiet acronis_mms 2>/dev/null; then
    ui_line "${GREEN}${S_CHECK}${RESET} acronis_mms service active"
  else
    ui_line "${YELLOW}${S_OFF}${RESET} acronis_mms not active (check: systemctl status acronis_mms)"
  fi
  (( unreg_ok )) || ui_line "${YELLOW}${S_OFF}${RESET} unregister step had failed (continued on request)"

  ui_bar
  if (( rc == 0 )); then
    success "${BOLD}Re-register completed${RESET} — $(hostname) is registered to $addr"
    ui_line "${DIM}Next: in the portal, check the machine is online; apply a protection plan${RESET}"
    ui_line "${DIM}if the token did not include one.${RESET}"
    audit "reregister: OK target=$addr"
  else
    error "${BOLD}Re-register FAILED${RESET} (RegisterAgent exit $rc) — the machine is probably NOT registered now"
    ui_line "${DIM}Check: token not expired (default 3 days), right tenant, exact data center${RESET}"
    ui_line "${DIM}address, network ports (CVT port checker, c). Output of RegisterAgent is above.${RESET}"
    ui_line "${DIM}Then run Re-register again with a new token.${RESET}"
    audit "reregister: FAILED rc=$rc target=$addr"
  fi
  pause
  return "$rc"
}

##############  COMPONENT CHECK  #############
# 2.7.0: inventory of installed Acronis components
check_components() {
  local vf=/opt/acronis/var/aakore/installer.version av="(not installed)"
  if [[ -r $vf ]]; then
    local maj min pat build
    maj=$(grep -oP 'MAJOR_VERSION=\K[0-9]+' "$vf" 2>/dev/null)
    min=$(grep -oP 'MINOR_VERSION=\K[0-9]+' "$vf" 2>/dev/null)
    pat=$(grep -oP 'PATCH_VERSION=\K[0-9]+' "$vf" 2>/dev/null)
    build=$(grep -oP 'BUILD_NUMBER=\K[0-9]+' "$vf" 2>/dev/null)
    [[ -n $maj ]] && av="$maj.$min.$pat (build $build)"
  fi
  ui_section "Agent version" "$av"

  local regf=/usr/lib/Acronis/BackupAndRecoveryAgent.reg nm vr regs="" nreg=0
  ui_section "Registered agents"
  if [[ -r $regf ]]; then
    regs=$(awk '
      /MachineManager\\AgentInfo\\/ { ai=1 }
      ai && /<name>DisplayName<\/name>/ { dn=1 }
      dn && /<value>/ { gsub(/.*<value>|<\/value>.*/,""); name=$0; dn=0 }
      ai && /<name>Version<\/name>/ { vn=1 }
      vn && /<value>/ { gsub(/.*<value>|<\/value>.*/,""); ver=$0; vn=0 }
      name != "" && ver != "" { print name "\t" ver; name=""; ver=""; ai=0 }' "$regf" | head -20)
    while IFS=$'\t' read -r nm vr; do
      [[ -n $nm ]] || continue
      nreg=$(( nreg + 1 ))
      printf '%s%s%s  %s%s%s %-32s %s%s%s\n' "$GRAY" "$S_BAR" "$RESET" "$GREEN" "$S_CHECK" "$RESET" "$nm" "$DIM" "$vr" "$RESET"
    done <<< "$regs"
    (( nreg == 0 )) && ui_line "${DIM}registry found, but no agent entries${RESET}"
  else
    ui_line "${DIM}no agent registry found (agent not installed)${RESET}"
  fi

  local f flist="" nfeat=0
  for f in BackupAndRecoveryAgent BackupAndRecovery CPS Schedule CommandLineTool VirtualWare PyTools; do
    if [[ -d /usr/lib/Acronis/$f ]]; then flist+="${GREEN}${S_CHECK}${RESET} $f  "; nfeat=$(( nfeat + 1 ))
    else flist+="${RED}${S_CROSS}${RESET} ${DIM}$f${RESET}  "; fi
  done
  ui_section "Feature dirs" "/usr/lib/Acronis"
  ui_line "$flist"

  local snap=missing dk=''
  ui_section "Kernel module" "snapapi"
  # Not lsmod | grep -q: grep ends at the first match, lsmod can then die of SIGPIPE,
  # and with pipefail a loaded module looks as if it were missing.
  if [[ $(lsmod 2>/dev/null) == *snapapi* ]]; then
    local modver
    snap=loaded
    modver=$(modinfo snapapi26 2>/dev/null | awk -F': +' '/^version:/{print $2}')
    ui_line "${GREEN}${S_ON}${RESET} loaded in kernel${modver:+ ${DIM}v$modver${RESET}}"
  elif dk=$(dkms status 2>/dev/null); [[ ${dk,,} == *snapapi* ]]; then
    snap=built
    ui_line "${YELLOW}${S_OFF}${RESET} built via DKMS but not loaded — a reboot may be needed"
  else
    ui_line "${RED}${S_CROSS}${RESET} not loaded — check: lsmod | grep snapapi"
  fi

  # 3.1.2: one final verdict (the inventory used to end without a summary)
  ui_bar
  if [[ $av == "(not installed)" && $nreg -eq 0 ]]; then
    warn "${BOLD}Component check completed${RESET} — no Acronis agent installed on this machine"
  elif [[ $snap == loaded ]]; then
    success "${BOLD}Component check completed${RESET} — agent $av ${S_DOT} $nreg registered agent(s) ${S_DOT} $nfeat/7 feature dirs ${S_DOT} snapapi loaded"
  else
    warn "${BOLD}Component check completed${RESET} — agent $av ${S_DOT} $nreg registered agent(s), but snapapi is NOT loaded (backups of volumes will fail; a reboot may be needed)"
  fi
  audit "components checked: agent=$av reg=$nreg feat=$nfeat snapapi=$snap"
  pause
}

##############  COLLECT SYSTEM INFO  ###########
# Official Acronis KB: system report (Linux)
#   new agents (>= 11.8.177): /usr/lib/Acronis/BackupAndRecovery/systeminfo
#     -> report lands in /var/lib/Acronis/sysinfo/
#   old agents: acrocmd sysinfo --loc=/full_path_to_report/file_name
collect_sysinfo() {
  local SI_BIN=/usr/lib/Acronis/BackupAndRecovery/systeminfo
  local SI_DIR=/var/lib/Acronis/sysinfo
  local stamp report dest started rc
  stamp=$(date +%Y%m%d_%H%M%S)
  report="system_report_${stamp}"

  info "Official Acronis system report (KB) — may take a while depending on log size."
  ui_line "${DIM}Errors about a log that 'cannot be collected' are expected — collection continues.${RESET}"

  # method 1: new agent systeminfo binary
  if [[ -x $SI_BIN ]]; then
    ui_line "${DIM}method: systeminfo binary (agent >= 11.8.177)${RESET}"
    started=$(date +%s)
    run_bg "Collecting system report" bash -c 'exec "$1" >/dev/null 2>&1' _ "$SI_BIN"
    rc=$?
    # 3.0.0: only accept a report created by THIS run — before, a failed run
    # silently copied an old report and announced it as freshly collected
    local f newest="" nt=0 ft
    if [[ -d $SI_DIR ]]; then
      for f in "$SI_DIR"/*; do
        [[ -e $f ]] || continue
        ft=$(stat -c%Y "$f" 2>/dev/null || echo 0)
        (( ft >= started - 1 && ft > nt )) && { newest=$f; nt=$ft; }
      done
    fi
    if [[ -n $newest ]]; then
      dest="$OUT_DIR/$report"
      # the copy is 644: if the report itself is not for everyone, the folder is not either
      if _out_mkdir "$report" "$( (( 8#$(stat -c %a -- "$newest") & 4 )) && echo 755 || echo 700 )" \
         && _publish "$newest" "$(basename "$newest")" "$dest"; then
        success "Report saved: $dest/$(basename "$newest")"
        pause; return 0
      fi
      error "copy failed"
    else
      error "No new report in $SI_DIR (systeminfo exit $rc)"
    fi
    pause
    return 1
  fi

  # method 2: old agents / acrocmd
  if command -v acrocmd >/dev/null 2>&1; then
    # acrocmd writes to a path, so to a private folder; the user gets a copy
    local w loc
    _private_dir w || { error "Not started: $TRUST_WHY"; pause; return 1; }
    loc="$w/$report"
    ui_line "${DIM}method: acrocmd sysinfo (older agents)${RESET}"
    run_bg "Collecting system report" bash -c 'exec "$1" sysinfo --loc="$2" >/dev/null 2>&1' _ acrocmd "$loc"
    rc=$?
    if [[ -d $loc ]]; then tar -czf "$loc.tar.gz" -C "$w" "$report" 2>/dev/null; loc+=.tar.gz; fi
    if [[ ! -e $loc ]]; then
      warn "No report was written (exit $rc)"
      (( rc == 0 )) && rc=1
    elif _publish "$loc" "${loc##*/}"; then
      success "Report saved: $OUT_DIR/${loc##*/}"
    else
      rc=1
    fi
    _drop_private "$w"
    pause
    return "$rc"
  fi

  error "No collection method available:"
  ui_line "- $SI_BIN missing (agent not installed or < 11.8.177)"
  ui_line "- acrocmd not found in PATH"
  pause
  return 1
}

##############  COLLECT SERVICE LOGS  ##########
# 3.4.0: quick, time-limited bundle of the agent's service logs + an
# on-screen anomaly summary, for our own troubleshooting (Collect sysinfo,
# r, stays the full official report for Acronis support).
# Log folders per the Acronis KB "Acronis Cyber Protect log locations"
# (KB 60371): MMS logs (mms.*.log, zmq_client_sessions.*.log — agent <->
# management server), service process logs, /var/log/Acronis, /opt/acronis.
# The KB page only renders with JavaScript, so every folder is checked at
# run time and skipped when absent (paths differ between agent versions).
SVC_LOG_ROOTS=(
  /var/lib/Acronis/BackupAndRecovery/MMS
  /var/lib/Acronis/ServiceProcess/logs
  /var/log/Acronis
  /opt/acronis
)
SVC_LOG_UNITS=(aakore acronis_mms acronis_schedule acronis_kmod_service)
SVC_LOG_MAX=$(( 200 * 1024 * 1024 ))    # bundle cap before compression
SVC_LOG_FILE_MAX=$(( 50 * 1024 * 1024 )) # one file larger than this: keep its tail

collect_service_logs() {
  local sel days since_epoch since_str ts host name stage bundle f rel sz total=0 n_files=0 n_trunc=0 n_skip=0
  local -a files=() findings=() errfiles=()
  host=$(hostname); ts=$(date +%Y%m%d_%H%M%S)
  name="service_logs_${host}_${ts}"

  info "Collects the Acronis service logs of a time range + an anomaly summary."
  ui_line "${DIM}Fast, for our own troubleshooting. For Acronis support use Collect sysinfo (r).${RESET}"
  STEP_N=0; STEP_TOTAL=4

  # 1. time range
  step "Time range"
  ui_select sel "Logs from the last ..." 1 \
    "|24 hours|" "|3 days|default" "|7 days|" "|All logs|can be large" \
    || { warn "Log collection cancelled — nothing collected."; pause; return 1; }
  case $sel in 0) days=1;; 1) days=3;; 2) days=7;; *) days=0;; esac
  if (( days )); then
    since_epoch=$(( $(date +%s) - days * 86400 ))
  else
    since_epoch=0
  fi
  since_str=$(date -d "@$since_epoch" '+%Y-%m-%d %H:%M:%S')

  stage=$(mktemp -d) || { error "Cannot create a temp folder"; pause; return 1; }
  mkdir -p "$stage/$name"/{acronis,systemd,kernel,system,tool}
  local S="$stage/$name"

  # 2. collect
  step "Collecting"
  # 2a. Acronis log files changed in the range (incl. rotated), newest first
  local root found_roots=0
  for root in "${SVC_LOG_ROOTS[@]}"; do
    if [[ -d $root ]]; then
      found_roots=$((found_roots + 1))
    else
      ui_line "${DIM}${S_OFF} not found: $root${RESET}"
    fi
  done
  mapfile -t files < <(
    for root in "${SVC_LOG_ROOTS[@]}"; do
      [[ -d $root ]] || continue
      find "$root" -maxdepth 5 -type f \( -name '*.log' -o -name '*.log.[0-9]*' -o -name '*.log.gz' \) \
           -newermt "$since_str" -printf '%T@\t%s\t%p\n' 2>/dev/null
    done | sort -t$'\t' -k1,1nr | awk -F'\t' '!seen[$3]++ {print $2 "\t" $3}')
  local line
  for line in ${files[@]+"${files[@]}"}; do
    sz=${line%%$'\t'*}; f=${line#*$'\t'}
    rel="$S/acronis${f}"
    if (( total >= SVC_LOG_MAX )); then
      n_skip=$((n_skip + 1)); echo "$f (skipped: bundle cap reached)" >> "$S/acronis/_skipped.txt"; continue
    fi
    mkdir -p "$(dirname "$rel")"
    if (( sz > SVC_LOG_FILE_MAX )); then
      tail -c "$SVC_LOG_FILE_MAX" "$f" > "$rel" 2>/dev/null; sz=$SVC_LOG_FILE_MAX
      n_trunc=$((n_trunc + 1)); echo "$f (kept the last 50 MB)" >> "$S/acronis/_truncated.txt"
    else
      cp -p "$f" "$rel" 2>/dev/null || continue
    fi
    total=$((total + sz)); n_files=$((n_files + 1))
  done
  local extra=""
  (( n_trunc )) && extra+=" ${S_DOT} $n_trunc truncated to 50 MB"
  (( n_skip ))  && extra+=" ${S_DOT} $n_skip skipped (200 MB cap)"
  ui_line "${GREEN}${S_CHECK}${RESET} Acronis logs: $n_files file(s), $(_ui_human "$total")$extra"

  # 2b. systemd units
  local u
  for u in "${SVC_LOG_UNITS[@]}"; do
    systemctl status "$u" --no-pager -l > "$S/systemd/status_$u.txt" 2>&1
    command -v journalctl >/dev/null 2>&1 && \
      journalctl -u "$u" --since "$since_str" --no-pager > "$S/systemd/journal_$u.log" 2>&1
  done
  ui_line "${GREEN}${S_CHECK}${RESET} systemd: status + journal of ${#SVC_LOG_UNITS[@]} services"

  # 2c. kernel / snapapi
  {
    echo "== uname -a"; uname -a
    echo; echo "== lsmod | grep snapapi"; lsmod 2>/dev/null | grep -i snapapi || echo "(snapapi not loaded)"
    echo; echo "== dkms status"; command -v dkms >/dev/null 2>&1 && dkms status 2>&1 || echo "(dkms not installed)"
  } > "$S/kernel/kernel.txt" 2>&1
  { dmesg 2>/dev/null | grep -i snapapi
    command -v journalctl >/dev/null 2>&1 && journalctl -k --since "$since_str" --no-pager 2>/dev/null | grep -i snapapi
  } > "$S/kernel/snapapi_messages.log"
  ui_line "${GREEN}${S_CHECK}${RESET} kernel: version, snapapi module + messages"

  # 2d. system context
  local portal_ok=0 ntp=unknown var_free_kb
  timeout 3 bash -c "exec 3<>/dev/tcp/${PORTAL_HOST}/443" 2>/dev/null && portal_ok=1
  if command -v timedatectl >/dev/null 2>&1; then
    ntp=$(timedatectl show -p NTPSynchronized --value 2>/dev/null)
    [[ -z $ntp ]] && ntp=$(timedatectl 2>/dev/null | awk -F': *' '/synchronized/ {print $2; exit}')
    [[ -z $ntp ]] && ntp=unknown
  fi
  var_free_kb=$(df -Pk /var 2>/dev/null | awk 'NR==2 {print $4}')
  {
    echo "== collected $(date '+%F %T %Z') on $host, range: since $since_str"
    echo; echo "== /etc/os-release"; cat /etc/os-release 2>/dev/null
    echo; echo "== uptime"; uptime
    echo; echo "== df -h"; df -h / /var /tmp 2>/dev/null
    echo; echo "== free -m"; free -m 2>/dev/null
    echo; echo "== timedatectl"; timedatectl 2>/dev/null || echo "(not available)"
    echo; echo "== portal ${PORTAL_HOST}:443"; (( portal_ok )) && echo reachable || echo UNREACHABLE
  } > "$S/system/system.txt" 2>&1
  ui_line "${GREEN}${S_CHECK}${RESET} system: OS, disk, memory, time sync, portal reachability"

  # 2e. this tool's own logs (never the token options-file)
  # -d: a log swapped for a link after find saw it must not be followed
  ( _enter "$OUT_DIR" && find . -maxdepth 1 -type f -links 1 \( -name 'acronis-install-*.log' -o -name 'audit.log' \) \
       -exec cp -dp -- {} "$S/tool/" \; ) 2>/dev/null
  ui_line "${GREEN}${S_CHECK}${RESET} tool: install logs + audit log"

  # 3. anomaly summary
  step "Findings"
  for u in aakore acronis_mms acronis_schedule; do
    systemctl is-active --quiet "$u" 2>/dev/null || findings+=("${RED}${S_CROSS}${RESET} $u is not active")
  done
  [[ $'\n'$(lsmod 2>/dev/null) == *$'\n'snapapi* ]] || findings+=("${RED}${S_CROSS}${RESET} snapapi kernel module not loaded (volume backups fail)")
  (( portal_ok )) || findings+=("${RED}${S_CROSS}${RESET} portal ${PORTAL_HOST}:443 unreachable")
  [[ -n $var_free_kb ]] && (( var_free_kb < 1048576 )) && \
    findings+=("${YELLOW}${S_WARN}${RESET} only $(_ui_human $((var_free_kb * 1024))) free on /var (logs and DB live there)")
  [[ $ntp == no ]] && findings+=("${YELLOW}${S_WARN}${RESET} system clock not NTP-synchronized (cloud connections can fail)")

  # ERROR / FATAL lines per collected Acronis log (plain-text files only)
  local cnt rx='(^|[^A-Za-z])(ERROR|Error|FATAL|Fatal|CRITICAL|Critical)([^A-Za-z]|$)'
  while IFS= read -r f; do
    [[ $f == *.gz ]] && continue
    cnt=$(grep -cE "$rx" "$f" 2>/dev/null); cnt=${cnt:-0}
    (( cnt > 0 )) && errfiles+=("$cnt"$'\t'"$f")
  done < <(find "$S/acronis" -type f ! -name '_*.txt' 2>/dev/null)
  {
    echo "Acronis service log collection — $host — $(date '+%F %T %Z')"
    echo "Range: since $since_str ($( (( days )) && echo "$days day(s)" || echo all))"
    echo
    echo "== Findings"
    if (( ${#findings[@]} )); then printf '%s\n' "${findings[@]}" | sed 's/\x1b\[[0-9;]*m//g'; else echo "none"; fi
    echo
    echo "== ERROR/FATAL lines per log file"
    if (( ${#errfiles[@]} )); then
      printf '%s\n' "${errfiles[@]}" | sort -t$'\t' -k1,1nr | sed "s|$S/acronis||"
      echo
      echo "== Last ERROR/FATAL lines of the 5 files with the most errors"
      printf '%s\n' "${errfiles[@]}" | sort -t$'\t' -k1,1nr | head -5 | cut -f2 | while read -r f; do
        echo "-- ${f#$S/acronis}"; grep -E "$rx" "$f" | tail -n 4
      done
    else
      echo "none"
    fi
  } > "$S/SUMMARY.txt"

  local fl
  for fl in ${findings[@]+"${findings[@]}"}; do ui_line "$fl"; done
  if (( ${#errfiles[@]} )); then
    local c p
    while IFS=$'\t' read -r c p; do
      ui_line "${YELLOW}${S_WARN}${RESET} $c ERROR/FATAL line(s) in ${p#$S/acronis}"
    done < <(printf '%s\n' "${errfiles[@]}" | sort -t$'\t' -k1,1nr | head -5)
    (( ${#errfiles[@]} > 5 )) && ui_line "${DIM}... and $(( ${#errfiles[@]} - 5 )) more file(s) — see SUMMARY.txt${RESET}"
  fi
  local n_find=$(( ${#findings[@]} + ${#errfiles[@]} ))
  (( n_find == 0 )) && ui_line "${GREEN}${S_CHECK}${RESET} services active ${S_DOT} snapapi loaded ${S_DOT} portal reachable ${S_DOT} no ERROR lines"
  (( found_roots == 0 )) && ui_line "${YELLOW}${S_WARN}${RESET} no Acronis log folder found — is the agent installed?"

  # 4. package
  step "Package"
  bundle="$OUT_DIR/$name.tar.gz"
  if tar -czf "$stage/bundle.tar.gz" -C "$stage" "$name" 2>/dev/null \
     && _publish "$stage/bundle.tar.gz" "$name.tar.gz"; then
    sz=$(du -h "$stage/bundle.tar.gz" 2>/dev/null | cut -f1)
    rm -rf "$stage"
    ui_line "${GREEN}${S_CHECK}${RESET} $bundle ${DIM}($sz, SUMMARY.txt inside)${RESET}"
    audit "service logs: $bundle files=$n_files findings=$n_find range=${days:-all}d"
    ui_bar
    if (( n_find )); then
      warn "${BOLD}Log collection completed${RESET} — $n_find finding(s) above, bundle $sz: $bundle"
    else
      success "${BOLD}Log collection completed${RESET} — no anomalies found, bundle $sz: $bundle"
    fi
    ui_line "${DIM}Send it with Transfer outputs (t), or read SUMMARY.txt inside the bundle.${RESET}"
    pause; return 0
  fi
  rm -rf "$stage"
  audit "service logs: FAILED to create $bundle"
  ui_bar
  error "${BOLD}Log collection FAILED${RESET} — could not create $bundle (disk full?)"
  pause; return 1
}

##############  TRANSFER OUTPUTS  #############
# 2.9.15: ship all tool outputs (logs + sysinfo reports) to another host via
# SCP as one tarball. Acronis installer .bin files are NEVER included.
transfer_outputs() {
  local host user path port tarball staging n f sz pw rc
  local -a list=() show=()
  info "Sends tool logs + sysinfo reports to another host via SCP."
  ui_line "${DIM}Installer .bin files are never included.${RESET}"

  # Only regular files and folders of the output dir, never /tmp. Names are
  # handled NUL-separated and start with ./, so none can act as an option.
  while IFS= read -r -d '' f; do list+=("$f"); done < <(
    _enter "$OUT_DIR" 2>/dev/null && find . -maxdepth 1 \( -type f -o -type d \) \
      \( -name 'cvt_*.log' -o -name 'acropsh_*.log' -o -name 'acropsh_*.zip' \
         -o -name 'backup_traffic_*.log' -o -name 'acronis-install-*.log' \
         -o -name '*-service_summary.html' -o -name 'system_report_*' -o -name 'service_logs_*.tar.gz' \) \
      -print0 2>/dev/null | sort -z)
  n=${#list[@]}
  if (( n == 0 )); then
    error "No output files found in $OUT_DIR"
    ui_line "${DIM}Run the tools first (CVT / acropsh / Collect sysinfo)${RESET}"
    pause
    return 1
  fi
  for f in "${list[@]:0:12}"; do
    f=${f#./}; [[ $f == *[[:cntrl:]]* ]] && f=$(printf '%q' "$f")
    show+=("${DIM}$f${RESET}")
  done
  (( n > 12 )) && show+=("${DIM}... and $((n - 12)) more${RESET}")
  ui_note "Found $n item(s)" "${show[@]}"

  ui_text host "Destination host (IP/FQDN)" "" 1 || { warn "Cancelled"; pause; return 1; }
  ui_text user "SSH user" "root" || { warn "Cancelled"; pause; return 1; }
  while :; do
    ui_text port "SSH port" "22" || { warn "Cancelled"; pause; return 1; }
    [[ $port =~ ^[0-9]+$ ]] && (( port >= 1 && port <= 65535 )) && break
    warn "Port must be a number 1-65535"
  done
  # 3.0.0: default is RELATIVE (= remote user's home). The old default
  # "~/acronis-collected" was tilde-expanded on THIS machine (/root/...),
  # so non-root targets always fell back to /tmp.
  ui_text path "Destination directory" "acronis-collected" 0 "relative paths land in the remote user's home" \
    || { warn "Cancelled"; pause; return 1; }
  path=${path#\~/}

  # stage one tarball (keeps names/timestamps, single scp round-trip)
  staging=$(mktemp -d); CLEANUP_FILES+=("$staging")
  tarball="acronis-outputs_$(hostname)_$(date +%Y%m%d_%H%M%S).tar.gz"
  # --no-unquote: tar 1.26 (EL7) otherwise mangles names with a backslash.
  # Exit 1 = a log changed while being read (fine); 2 = files are missing.
  printf '%s\0' "${list[@]}" \
    | ( _enter "$OUT_DIR" || exit 2
        exec tar -cf "$staging/bundle.tar" --no-unquote --null -T - ) 2>/dev/null
  rc=$?
  if (( rc > 1 )); then
    error "Packing the files failed (tar exit $rc) — nothing was sent"
    rm -rf "$staging"; pause; return 1
  fi
  [[ -r $AUDIT_LOG ]] && tar -rf "$staging/bundle.tar" -C "$(dirname "$AUDIT_LOG")" "$(basename "$AUDIT_LOG")" 2>/dev/null
  gzip -c "$staging/bundle.tar" > "$staging/$tarball"
  rm -f "$staging/bundle.tar"
  sz=$(du -h "$staging/$tarball" | cut -f1)
  mapfile -t show < <(tar -tzf "$staging/$tarball" | head -12 | sed "s|^|${DIM}|; s|\$|${RESET}|")
  ui_note "Tarball $tarball" "${show[@]}" "${DIM}size: $sz${RESET}"

  ui_password pw "Password for $user@$host" 0 "leave empty to use SSH key authentication" \
    || { rm -rf "$staging"; warn "Cancelled — nothing was sent"; pause; return 1; }

  # 2.9.17: no sshpass. Password auth uses OpenSSH's NATIVE SSH_ASKPASS: a
  # tiny helper prints the password from an env var that only exists in
  # this subshell. setsid detaches the tty so ssh prefers askpass (needed
  # on OpenSSH < 8.4 without SSH_ASKPASS_REQUIRE=force).
  # 3.0.0: key auth gets BatchMode=yes (no hidden passphrase/password
  # prompt hanging behind the spinner) and the same mkdir pre-check.
  (
    local helper path_ok fb
    local -a common=(-o StrictHostKeyChecking=accept-new -o ConnectTimeout=10) pre=(env)
    [[ -n ${SSH_AUTH_SOCK:-} ]] && export SSH_AUTH_SOCK   # keys of the user's agent
    if [[ -n $pw ]]; then
      helper=$(mktemp)
      trap 'rm -f "$helper"' EXIT
      printf '#!/bin/sh\nprintf %%s "$ACRONIS_XFER_PW"\n' > "$helper"
      chmod 700 "$helper"
      export SSH_ASKPASS="$helper" SSH_ASKPASS_REQUIRE=force ACRONIS_XFER_PW=$pw DISPLAY=${DISPLAY:-:0}
      pre=(setsid)
    else
      common+=(-o BatchMode=yes)
    fi
    if ! "${pre[@]}" ssh -p "$port" "${common[@]}" "$user@$host" true </dev/null >/dev/null 2>&1; then
      error "SSH connection to $user@$host:$port failed — check host / user / password / key"
      exit 1
    fi
    success "Connected to $user@$host:$port"
    path_ok=$("${pre[@]}" ssh -p "$port" "${common[@]}" "$user@$host" \
      "mkdir -p -- '$path' 2>/dev/null; test -d '$path' && test -w '$path' && echo WRITABLE_OK" </dev/null 2>/dev/null)
    if [[ $path_ok != *WRITABLE_OK* ]]; then
      # 3.0.0: per-user fallback, mode 700 (was shared /tmp dir chmod 777)
      fb="/tmp/acronis-collected-$user"
      warn "Remote '$path' not writable for $user — using $fb"
      "${pre[@]}" ssh -p "$port" "${common[@]}" "$user@$host" "mkdir -p -m 700 -- '$fb'" </dev/null >/dev/null 2>&1
      path=$fb
    fi
    run_bg "Uploading $tarball ($sz)" "${pre[@]}" scp -q -P "$port" "${common[@]}" "$staging/$tarball" "$user@$host:$path/"
    rc=$?
    xfer_report "$rc" "$user" "$host" "$path" "$tarball"
    exit "$rc"
  )
  rc=$?
  unset pw
  rm -rf "$staging"
  pause
  return "$rc"
}

xfer_report() {
  if [[ $1 -eq 0 ]]; then
    success "Transfer OK: $2@$3:$4/$5"
    ui_line "${DIM}extract on destination: tar -xzf $4/$5${RESET}"
  else
    error "scp failed (exit $1) — check host/user/password/key + reachability"
  fi
}

check_services() {
  svc_table \
    aakore "Acronis Agent Core" \
    acronis_mms "Managed Machine Service" \
    acronis_schedule "Schedule Service" \
    acronis_kmod_service "Kernel Module Service"
  kmod_note
  if systemctl is-active --quiet acronis_mms 2>/dev/null; then
    success "Agent is healthy"
  else
    error "acronis_mms not running — agent NOT healthy"
  fi
  pause
}

##############  BACKUP TRAFFIC DEBUG  ##########
# 3.1.3: Acronis agent <-> cloud connections, NUMERIC ports.
# Before: `ss -t state established | grep ':443'` without -n — ss printed
# ports as service names (":https"), so the count was ALWAYS 0 and the
# verdict always said "NO agent-to-cloud connection" even while a backup
# was uploading. A plain ":443" match would also count every unrelated
# HTTPS connection (kubelet, apt, ...), so a connection now counts only if:
#   - it belongs to an Acronis process (mms, aakore, acronis*, schedul*,
#     acro*) and goes to an Acronis port (443, 8443, 44445, 55556,
#     7770-7800), or
#   - it goes to an Acronis cloud-storage data port (44445 / 55556), or
#   - its peer is one of the portal's IP addresses.
# Output: one "peer<TAB>process" line per connection.
agent_conns() {
  local ips=" ${1:-} "
  ss -tnp state established 2>/dev/null | awk -v ips="$ips" '
    /^(Recv-Q|Netid|State)/ { next }
    {
      n = 0; peer = ""
      for (i = 1; i <= NF; i++) if ($i ~ /:[0-9]+$/) { n++; if (n == 2) peer = $i }
      if (peer == "") next
      port = peer; sub(/.*:/, "", port)
      ip = peer;   sub(/:[0-9]+$/, "", ip); gsub(/^\[|\]$/, "", ip); sub(/^::ffff:/, "", ip)
      proc = ""
      if (match($0, /users:\(\("[^"]+"/)) proc = substr($0, RSTART + 9, RLENGTH - 10)
      acr_proc = (proc ~ /acronis|aakore|^mms$|^schedul|^acro/)
      acr_port = (port ~ /^(443|8443|44445|55556)$/ || (port >= 7770 && port <= 7800))
      if ((acr_proc && acr_port) || port ~ /^(44445|55556)$/ || index(ips, " " ip " ") > 0)
        print peer "\t" (proc == "" ? "-" : proc)
    }'
}

run_backup_traffic_debug() {
  local name; name="backup_traffic_$(hostname)_$(date +%F).log"
  local output_file   # private while it is written, copied to the output folder at the end
  local iface rx0 tx0 rx1 tx1 rate_rx rate_tx cum_rx cum_tx line stopkey
  local rc samples=0 idle=0 nconn=0 maxconn=0 portal_ips verdict conns peer proc avg_tx
  cum_rx=0; cum_tx=0

  iface=$(ip route get 1.1.1.1 2>/dev/null | grep -oP 'dev \K[^ ]+')
  [[ -z $iface ]] && { error "No default route — cannot pick the NIC"; pause; return 1; }
  portal_ips=$(getent hosts "$PORTAL_HOST" 2>/dev/null | awk '{print $1}' | sort -u | tr '\n' ' ')

  output_file=$(mktemp) || { error "Cannot create a temp file"; pause; return 1; }
  CLEANUP_FILES+=("$output_file"); LIVE_LOG=$output_file LIVE_NAME=$name

  info "Live RX/TX on NIC ${BOLD}$iface${RESET}"
  ui_line "${DIM}log: $OUT_DIR/$name (written when you stop)${RESET}"

  # phase 1: agent-to-cloud connection snapshot
  conns=$(agent_conns "$portal_ips")
  nconn=$(grep -c . <<< "$conns")
  maxconn=$nconn
  ui_section "Agent-to-cloud connections" "$nconn found ${S_DOT} ss -tnp"
  {
    echo "=== Agent-to-cloud connections (peer / process) ==="
    printf '%s\n' "${conns:-none}"
    echo ""
    echo "=== All established TCP (ss -tnp, for reference) ==="
    ss -tnp state established 2>/dev/null
  } > "$output_file"
  if (( nconn > 0 )); then
    while IFS=$'\t' read -r peer proc; do
      ui_line "${GREEN}${S_CHECK}${RESET} $(printf '%-28s' "$peer") ${DIM}$proc${RESET}"
    done <<< "$(head -10 <<< "$conns")"
    (( nconn > 10 )) && ui_line "${DIM}... and $(( nconn - 10 )) more (see log)${RESET}"
  else
    ui_line "${YELLOW}${S_OFF}${RESET} none identified ${DIM}(full ss output is in the log)${RESET}"
  fi

  # phase 2: live rate monitor, 2s sampling, q to stop
  ui_section "Live traffic" "every 2s ${S_DOT} press q to stop"
  echo "" >> "$output_file"
  read -r rx0 tx0 < <(awk -v i="$iface" '{sub(/^ +/,"")} $1==i":" {print $2, $10}' /proc/net/dev)
  sleep 2
  while :; do
    read -r rx1 tx1 < <(awk -v i="$iface" '{sub(/^ +/,"")} $1==i":" {print $2, $10}' /proc/net/dev)
    rate_rx=$(( (rx1 - rx0) / 2 / 1024 ))
    rate_tx=$(( (tx1 - tx0) / 2 / 1024 ))
    cum_rx=$((cum_rx + (rx1 - rx0)))
    cum_tx=$((cum_tx + (tx1 - tx0)))
    samples=$((samples + 1))
    printf -v line '%(%H:%M:%S)T  RX %6d KB/s  TX %6d KB/s  agent conns %2d  (total RX %s MB / TX %s MB)' -1 "$rate_rx" "$rate_tx" "$nconn" \
      "$(awk -v b="$cum_rx" 'BEGIN{printf "%.1f", b/1048576}')" "$(awk -v b="$cum_tx" 'BEGIN{printf "%.1f", b/1048576}')"
    echo "$line" >> "$output_file"
    ui_line "$line"
    read -rsn1 -t 2 stopkey 2>/dev/null; rc=$?
    # > 128: no key within 2 s. Any other failure: the input has ended, and
    # this loop would run on forever without a pause
    (( rc > 0 && rc <= 128 )) && break
    [[ $rc == 0 && ${stopkey,,} == q ]] && break
    nconn=$(agent_conns "$portal_ips" | grep -c .)
    (( nconn > maxconn )) && maxconn=$nconn
    # 3.1.3: "idle" = upload (TX) below 5 KB/s — the whole NIC is never
    # exactly 0 B/s on a busy host, so the old rx==0 && tx==0 never fired
    if (( rate_tx < 5 )); then idle=$((idle + 1)); else idle=0; fi
    rx0=$rx1; tx0=$tx1
  done
  avg_tx=$(( samples > 0 ? cum_tx / (samples * 2) / 1024 : 0 ))

  # phase 3: verdict
  ui_bar
  if (( maxconn == 0 && avg_tx >= 50 )); then
    verdict="Upload traffic is flowing (avg TX $avg_tx KB/s) but no connection could be attributed to the Acronis agent. Check the connection list in the log - the agent process may use a name this tool does not know yet."
    warn "${BOLD}Traffic debug completed${RESET} — $verdict"
  elif (( maxconn == 0 )); then
    verdict="NO agent-to-cloud connection found and no upload traffic (avg TX $avg_tx KB/s). Backup cannot upload - check network/firewall or agent registration."
    error "${BOLD}Traffic debug completed${RESET} — $verdict"
  elif (( idle >= 3 )); then
    verdict="Agent connection present ($maxconn) but upload below 5 KB/s for the last $idle samples. Upload stalled - likely cloud-side or agent pipeline issue (not local network)."
    warn "${BOLD}Traffic debug completed${RESET} — $verdict"
  else
    verdict="Agent connection present ($maxconn) and upload flowing (avg TX $avg_tx KB/s) - network healthy. If portal progress is stuck, the cause is elsewhere (plan/portal side)."
    success "${BOLD}Traffic debug completed${RESET} — $verdict"
  fi
  {
    echo ""
    echo "=== Verdict ==="
    echo "$verdict"
    echo "Portal IPs: ${portal_ips:-unresolved}"
    echo "Samples: $samples"
  } >> "$output_file"
  LIVE_LOG=''
  _publish "$output_file" "$name"
  rm -f -- "$output_file"
  ui_line "${DIM}portal IPs: ${portal_ips:-unresolved} ${S_DOT} samples: $samples ${S_DOT} log: $OUT_DIR/$name${RESET}"
  pause
  return 0
}

##############  CVT TOOL  #####################
run_cvt_tool() {
  local w rc
  # CVT runs as root and reads the portal password: download, program, password
  # pipe and output stay in a private folder, the output folder gets the log.
  if ! _room 0 100 || ! _private_dir w; then error "CVT not started: $TRUST_WHY"; pause; return 1; fi
  _run_cvt "$w"; rc=$?
  _drop_private "$w"
  pause
  return "$rc"
}

_run_cvt() {   # private folder
  local w=$1 log; log="cvt_$(hostname)_$(date +%F).log"
  local output_file="$w/cvt.log" exe="$w/cvt_tool/msp_port_checker_packed.exe"

  if ! download "https://dl.acronis.com/u/support/KB/Linux64.zip" "$w/Linux64.zip" "Downloading CVT"; then
    error "CVT download failed (network?)"
    return 1
  fi
  check_and_install_unzip || return 1
  if ! unzip -tq "$w/Linux64.zip" >/dev/null 2>&1 || ! unzip -q -o "$w/Linux64.zip" -d "$w/cvt_tool"; then
    error "unzip failed"; return 1
  fi
  [[ -f $exe && ! -L $exe ]] || { error "CVT not found in the downloaded ZIP"; return 1; }
  chmod 700 "$exe"
  [[ -x $exe ]] || { error "Cannot run programs from /var/lib (mounted noexec?)"; return 1; }

  info "Enter your ${BOLD}Acronis portal${RESET} credentials ($PORTAL_HOST)"
  local LOGIN PASSWORD
  ui_text LOGIN "Portal login" "" 1 || { warn "Cancelled"; return 1; }
  # 2.2.1: the packed CVT binary re-enables tty echo on its own prompt —
  # bash reads the password hidden and feeds it to CVT's stdin instead.
  ui_password PASSWORD "Password" 1 "input hidden" || { warn "Cancelled"; return 1; }

  # 2.10.2: 2FA support — FIFO relay keeps stdin open: password first, then
  # live keystrokes (OTP) relayed until the binary exits. Writer reads
  # /dev/tty explicitly (background jobs get stdin=/dev/null).
  # Output is NOT piped through ui_pipe: its OTP prompt has no newline and
  # would stay invisible in a line-buffered filter.
  ui_section "CVT output" "log: $OUT_DIR/$log"
  local fifo="$w/.cvt_in"
  mkfifo -m 600 "$fifo" || { error "Cannot create the password pipe"; return 1; }
  { printf '%s\n' "$PASSWORD"; exec cat; } < /dev/tty > "$fifo" &
  BG_PID=$!
  ( _private_exec "$w" clean timeout 300 "$exe" -u="$LOGIN" -h="$PORTAL_HOST" ) < "$fifo" 2>&1 | tee "$output_file"
  local rc=${PIPESTATUS[0]}
  kill "$BG_PID" 2>/dev/null; BG_PID=''
  rm -f "$fifo"
  I_SECRET=$PASSWORD
  unset PASSWORD
  _redact < "$output_file" > "$w/.out" && _publish "$w/.out" "$log"
  I_SECRET=''

  # 2.10.3: CVT exits non-zero (6) when 2FA is enabled and the machine has no
  # cloud auth certificate yet (KB 47678) — port checks still passed.
  # 3.1.2: exactly ONE final verdict (the 2FA case printed two successes)
  ui_bar
  if grep -q 'No speed test done' "$output_file" 2>/dev/null; then
    rc=0
    success "${BOLD}CVT completed${RESET} — all port checks passed to $PORTAL_HOST"
    ui_line "${YELLOW}${S_WARN}${RESET} speed test skipped by design: 2FA enabled and no cloud certificate yet (KB 47678)"
    ui_line "${DIM}It runs normally after the first backup (certificates are issued during backups).${RESET}"
  elif [[ $rc -eq 0 ]]; then
    success "${BOLD}CVT completed${RESET} — port check against $PORTAL_HOST finished (results above)"
  elif [[ $rc -eq 124 ]]; then
    error "${BOLD}CVT FAILED${RESET} — timed out after 300 s (no answer / waiting for input)"
  else
    error "${BOLD}CVT FAILED${RESET} (exit $rc) — see the output above"
  fi
  ui_line "${DIM}log: $OUT_DIR/$log${RESET}"
  return "$rc"
}

##############  ACROPSH  ######################
_fetch_acropsh() {   # url user-agent cookiejar zip
  local code rc
  ( _fetch curl -sL --max-time 60 -A "$2" -c "$3" -o /dev/null "$1" 2>/dev/null )
  code=$(_fetch curl -sL --max-time 180 -A "$2" -b "$3" -o "$4" -w '%{http_code}' "$1&download=1" 2>/dev/null); rc=$?
  [[ $rc == 51 || $rc == 60 || $rc == 77 ]] && return "$rc"   # certificate not trusted
  [[ $rc == 0 && $code == 200 ]]
}
run_acropsh() {
  # Official source (KB 67276). SharePoint rejects anonymous direct downloads
  # with 401 unless the share page was visited first (session cookie).
  local acropsh_url='https://acronis.sharepoint.com/:u:/s/SupportShareExternal/SAT/EZdG6C6SzMZFiSbypQmTi6kB48MuOQxqfG8JoIvxw4dhnQ?e=zyelOA'
  local share_ua='Mozilla/5.0 (X11; Linux x86_64; rv:128.0) Gecko/20100101 Firefox/128.0'
  local cookiejar; cookiejar=$(mktemp); CLEANUP_FILES+=("$cookiejar")
  local zip_file extract_dir w code   # w: private folder, its scripts run as root

  command -v python3 >/dev/null 2>&1 || { error "python3 not found — acropsh needs Python 3"; pause; return 1; }
  if ! _room 0 100 || ! _private_dir w; then error "acropsh not started: $TRUST_WHY"; pause; return 1; fi
  zip_file="$w/acropsh.zip"

  # 2.3.0: two-step download — visit page for cookie, then fetch with it
  run_bg "Downloading acropsh" _fetch_acropsh "$acropsh_url" "$share_ua" "$cookiejar" "$zip_file"
  code=$?
  rm -f "$cookiejar"

  _cert_hint "$code"
  if [[ $code -ne 0 ]]; then
    _drop_private "$w"
    zip_file="$OUT_DIR/acropsh.zip"
    error "Download failed (SharePoint link requires auth / expired)"
    if [[ ! -e $zip_file && ! -L $zip_file ]]; then
      ui_line "${DIM}Workaround: download it in a browser, then: sudo cp <the zip> $zip_file${RESET}"
      ui_line "${DIM}and run this item again.${RESET}"
      pause; return 1
    fi
    # A manual zip is checked like a local installer and always needs a typed yes.
    info "Found a manually saved $zip_file"
    _trusted_copy "$zip_file" always zip_file; code=$?
    if (( code == 2 )); then
      info "acropsh cancelled — nothing was run"; audit "acropsh: manual zip not confirmed"
      pause; return 1
    elif (( code != 0 )); then
      error "Refused: $zip_file"
      ui_line "reason: ${TRUST_WHY:-it could not be checked}"
      ui_line "${DIM}fix: remove it, then: sudo cp <the zip> $zip_file${RESET}"
      audit "acropsh: refused $zip_file (${TRUST_WHY:-not checked})"
      pause; return 1
    fi
    w=${zip_file%/*}
  fi
  extract_dir="$w/x"

  check_and_install_unzip || { _drop_private "$w"; pause; return 1; }
  # 3.0.0: validate with unzip itself (`file` is missing on minimal images)
  if ! unzip -tq "$zip_file" >/dev/null 2>&1; then
    error "$(basename "$zip_file") is not a valid ZIP"
    _drop_private "$w"
    pause
    return 1
  fi

  mkdir "$extract_dir"
  if ! unzip -q "$zip_file" -d "$extract_dir" 2>/dev/null; then
    error "Failed to extract ZIP"
    _drop_private "$w"
    pause
    return 1
  fi

  local target_dir
  target_dir=$(find "$extract_dir" -name "linux_installation_healthcheck" -type d 2>/dev/null | head -n1)
  if [[ -z $target_dir ]]; then
    if [[ -f "$extract_dir/linuxAgentChecks.py" ]]; then
      target_dir="$extract_dir"
    else
      error "Unexpected folder structure. Extract contents:"
      find "$extract_dir" -type f | head -10 | ui_pipe
      _drop_private "$w"
      pause
      return 1
    fi
  fi

  ui_section "acropsh output" "$target_dir"
  # The report is written to TMPDIR = the private tmp, so it is always one of
  # this run. The user gets a copy, 644 and theirs.
  local rc=1 py=''
  if [[ -f "$target_dir/main.py" ]]; then py=main.py
  elif [[ -f "$target_dir/linuxAgentChecks.py" ]]; then py=linuxAgentChecks.py
  else error "No main.py or linuxAgentChecks.py found"
  fi
  if [[ -n $py ]]; then
    ( _private_exec "$w" clean bash -c 'cd -- "$1" && exec python3 "$2"' _ "$target_dir" "$py" ); rc=$?
  fi

  local report="" moved=""
  report=$(find "$w/tmp" -maxdepth 1 -type f -name '*-service_summary.html' -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -n1 | cut -d' ' -f2-)
  if [[ -n $report ]] && _publish "$report" "${report##*/}"; then
    moved="$OUT_DIR/${report##*/}"
    audit "acropsh report: $moved"
  fi

  ui_bar
  if [[ $rc -eq 0 && -n $moved ]]; then
    success "${BOLD}acropsh completed${RESET} — health report: $moved"
    ui_line "${DIM}fetchable over SFTP without root (owned by ${SUDO_USER:-${USER:-root}})${RESET}"
  elif [[ $rc -eq 0 ]]; then
    warn "${BOLD}acropsh completed${RESET}, but no new HTML report was created — check the output above"
  else
    error "${BOLD}acropsh FAILED${RESET} (exit $rc)${moved:+ — partial report: $moved}"
  fi

  # a manually provided acropsh.zip is kept, only its private copy goes
  _drop_private "$w"
  pause
  return "$rc"
}

##############  HELP  #######################
# 3.2.0: Help rewritten for readability. The old page was one 62-line
# scroll of dense paragraphs (top scrolled off-screen, jargon such as
# "mode-600" / "--no-purge", lines over 80 columns). Now:
#   - a topic picker that fits one screen (same shortcut letters as the menu)
#   - one short page per feature, always the same layout:
#       What it does / When to use it / You need / Steps / Result & files / Tips
#   - "Which feature should I use?" — from a situation to the right feature
#   - "Keys & settings" and "Files & contact"
# Page helpers — lines are kept under ~72 columns.
_h_page() {   # title shortcut
  clear
  ui_intro "HELP" "$1${2:+  ${S_DOT}  shortcut $2}"
}
_h_sec()  { ui_section "$1"; }
_h_txt()  { local l; for l in "$@"; do ui_line "$l"; done; }
_h_bul()  {
  local l
  for l in "$@"; do
    if [[ $l == "  "* ]]; then ui_line "  ${DIM}${l:2}${RESET}"; else ui_line "${CYAN}${S_DOT}${RESET} $l"; fi
  done
}
# an item starting with two spaces continues the previous one (no number/icon)
_h_num()  {
  local i=1 l
  for l in "$@"; do
    if [[ $l == "  "* ]]; then ui_line "  ${DIM}${l:2}${RESET}"; else ui_line "${CYAN}$i.${RESET} $l"; i=$((i+1)); fi
  done
}
_h_tip()  {
  local l
  for l in "$@"; do
    if [[ $l == "  "* ]]; then ui_line "  ${l:2}"; else ui_line "${YELLOW}${S_WARN}${RESET} $l"; fi
  done
}
_h_end()  {
  ui_bar
  printf '%s%s%s  %sPress any key to go back to Help%s' "$GRAY" "$S_END" "$RESET" "$DIM" "$RESET"
  read -rsn1 _ || true
  echo
}

help_topic() {
  case "$1" in
  i) _h_page "Install agent" i
     _h_sec "What it does";   _h_txt "Installs the Acronis backup agent and registers it to the portal."
     _h_sec "When to use it"; _h_txt "A server that has no Acronis agent yet."
     _h_sec "You need";       _h_bul "Registration token from the Acronis portal" "Root access (sudo)"
     _h_sec "Steps"
     _h_num "Installer: use a file already on this server, or download one" \
            "  (download: pick portal + version; the CPU-matching file is chosen)" \
            "Registration token (hidden while typing)" \
            "Component (Enter = standard agent, right for most servers)" \
            "Install runs with live output — 10 to 30 minutes is normal"
     _h_sec "Result & files"
     _h_txt "${GREEN}${S_OK}${RESET} \"Install completed — agent vX is running\"" \
            "Log and installer: ~/acronis-installer/"
     _h_sec "Tips"
     _h_tip "Do not press Ctrl-C while the installer runs: it stops it halfway." \
            "Over SSH, start the tool in tmux or screen. A lost session stops it too." \
            "Skip the download: sudo cp the .bin to ~/acronis-installer/ first." \
            "  (a file that belongs to you: type yes to confirm)"
     ;;
  u) _h_page "Uninstall agent" u
     _h_sec "What it does";   _h_txt "Removes the agent COMPLETELY: program, config, logs and registration."
     _h_sec "When to use it"; _h_txt "The server is retired or should no longer be backed up."
     _h_sec "Steps"
     _h_num "Check the service list on screen" "Answer Yes to confirm (No = nothing happens)" \
            "Wait for the uninstaller (about 1 minute)"
     _h_sec "Result"
     _h_txt "${GREEN}${S_OK}${RESET} \"Uninstall completed\" after a short verification" \
            "${YELLOW}${S_WARN}${RESET} \"traces remain\" = reboot the server and check again"
     _h_sec "Tips"
     _h_tip "Want the server to stay registered? Use Reinstall agent (e)." \
            "Also delete the machine in the portal if it will not come back."
     ;;
  e) _h_page "Reinstall agent" e
     _h_sec "What it does"
     _h_txt "Removes the agent but KEEPS its config and portal registration," \
            "then installs it again."
     _h_sec "When to use it"
     _h_bul "The agent is broken (services crash, backups keep failing)" \
            "You want a clean reinstall without registering the server again"
     _h_sec "Steps"
     _h_num "Answer Yes to confirm" \
            "Choose the installer (local file or download) — same as Install" \
            "Token: press Enter to keep the existing registration" \
            "Only now the old agent is removed, then installed again"
     _h_sec "Result"
     _h_txt "${GREEN}${S_OK}${RESET} \"Reinstall completed — running again (registration kept)\""
     _h_sec "Tips"
     _h_tip "Cancel (Esc) before step 4 = the current agent is not touched."
     ;;
  g) _h_page "Re-register agent" g
     _h_sec "What it does"
     _h_txt "Removes this machine's registration and registers it again with a" \
            "new token. The agent is not reinstalled."
     _h_sec "When to use it"
     _h_bul "Move the machine to another customer / tenant or portal" \
            "The machine shows offline or as unregistered in the portal" \
            "The machine was deleted in the portal by mistake"
     _h_sec "You need"
     _h_bul "A registration token (XXXX-XXXX-XXXX) for the target tenant:" \
            "  portal: Devices > All devices > Add > Registration token > Generate" \
            "The exact data center address (the URL after you log in)"
     _h_sec "Steps"
     _h_num "Portal: Datacomm preset, or type the data center address" \
            "Registration token (hidden while typing)" \
            "Confirm" "Unregister, then register (official Acronis RegisterAgent)"
     _h_sec "Result"
     _h_txt "${GREEN}${S_OK}${RESET} \"Re-register completed — registered to <address>\""
     _h_sec "Tips"
     _h_tip "Tokens last 3 days by default — if it fails, generate a new one." \
            "Apply a protection plan in the portal if the token had none."
     ;;
  s) _h_page "Check services" s
     _h_sec "What it does";   _h_txt "Shows whether the 4 Acronis services are running."
     _h_sec "When to use it"; _h_txt "First check when a backup fails or the machine is offline."
     _h_sec "Result"
     _h_txt "${GREEN}${S_OK}${RESET} \"Agent is healthy\"  = acronis_mms is running" \
            "${RED}${S_ERR}${RESET} \"NOT healthy\"       = acronis_mms is down"
     _h_sec "Tips"
     _h_tip "acronis_kmod_service \"inactive\" is NORMAL — it only runs after" \
            "  a kernel update to rebuild the snapapi module."
     ;;
  v) _h_page "Check components" v
     _h_sec "What it does"
     _h_txt "Lists what is installed: agent version, registered agents," \
            "program folders and the snapapi kernel module."
     _h_sec "When to use it"
     _h_bul "After an install, to confirm what was put on the server" \
            "Volume / disk backups fail (snapapi problem)"
     _h_sec "Result"
     _h_txt "${GREEN}${S_OK}${RESET} summary line with version, agents and snapapi" \
            "${YELLOW}${S_WARN}${RESET} \"snapapi is NOT loaded\" = reboot the server, then check again"
     ;;
  a) _h_page "acropsh health check" a
     _h_sec "What it does";   _h_txt "Runs Acronis' official Linux health check and makes an HTML report."
     _h_sec "When to use it"; _h_txt "The agent misbehaves, or Acronis support asks for a health report."
     _h_sec "You need";       _h_bul "python3 on the server" "Internet access to acronis.sharepoint.com"
     _h_sec "Result & files"
     _h_txt "${GREEN}${S_OK}${RESET} \"acropsh completed — health report: <path>\"" \
            "Report: ~/acronis-installer/*-service_summary.html (readable over SFTP)"
     _h_sec "Tips"
     _h_tip "Download blocked? Get the zip in a browser, sudo cp it to" \
            "  ~/acronis-installer/acropsh.zip, run this again, type yes."
     ;;
  c) _h_page "CVT port checker" c
     _h_sec "What it does";   _h_txt "Tests every network port the agent needs to reach the portal."
     _h_sec "When to use it"; _h_txt "Registration fails or the machine is offline (firewall suspected)."
     _h_sec "You need";       _h_bul "Your portal login and password (password is hidden)" "Your 2FA code, if 2FA is on"
     _h_sec "Result & files"
     _h_txt "${GREEN}${S_OK}${RESET} \"CVT completed\" — check the port results above it" \
            "Log: ~/acronis-installer/cvt_<host>_<date>.log"
     _h_sec "Tips"
     _h_tip "\"Speed test skipped\" with 2FA is normal before the first backup."
     ;;
  r) _h_page "Collect sysinfo" r
     _h_sec "What it does";   _h_txt "Creates the official Acronis system report (logs + configuration)."
     _h_sec "When to use it"; _h_txt "Acronis support or the cloud team asks for a system report."
     _h_sec "Result & files"
     _h_txt "${GREEN}${S_OK}${RESET} \"Report saved: <path>\"" \
            "Folder: ~/acronis-installer/system_report_<date_time>/"
     _h_sec "Tips"
     _h_tip "It can take several minutes on servers with large logs." \
            "Send it on with Transfer outputs (t)."
     ;;
  l) _h_page "Collect service logs" l
     _h_sec "What it does"
     _h_txt "Gathers the Acronis service logs of a time range into one .tar.gz" \
            "and shows what looks wrong (stopped services, ERROR lines, ...)."
     _h_sec "When to use it"
     _h_bul "The agent behaves oddly and you want to look at its logs yourself" \
            "The cloud team asks for the agent logs"
     _h_sec "Steps"
     _h_num "Pick the time range (Enter = last 3 days)" \
            "Wait a few seconds while the logs are collected" \
            "Read the Findings on screen"
     _h_sec "Result & files"
     _h_txt "${GREEN}${S_OK}${RESET} \"Log collection completed — no anomalies found\"" \
            "${YELLOW}${S_WARN}${RESET} \"... N finding(s)\" = check the list above it" \
            "Bundle: ~/acronis-installer/service_logs_<host>_<date>.tar.gz" \
            "  (SUMMARY.txt inside lists the findings and the last errors)"
     _h_sec "Tips"
     _h_tip "Full official report for Acronis support? Use Collect sysinfo (r)." \
            "Send the bundle with Transfer outputs (t). Max 200 MB of logs."
     ;;
  d) _h_page "Backup traffic debug" d
     _h_sec "What it does"
     _h_txt "Shows the agent's connections to the cloud and the live upload speed," \
            "then gives a verdict."
     _h_sec "When to use it"; _h_txt "A backup looks stuck (progress does not move in the portal)."
     _h_sec "Steps"
     _h_num "Start it WHILE the backup is running" "Watch a few lines (every 2 seconds)" "Press q for the verdict"
     _h_sec "Result"
     _h_txt "${GREEN}${S_OK}${RESET} healthy  = connection + upload OK; the cause is on the portal side" \
            "${YELLOW}${S_WARN}${RESET} stalled  = connected but nothing is uploaded" \
            "${RED}${S_ERR}${RESET} no connection = check firewall / network (then run CVT)"
     ;;
  t) _h_page "Transfer outputs" t
     _h_sec "What it does"
     _h_txt "Packs all logs and reports of this tool into one .tar.gz file" \
            "and copies it to another server with SCP."
     _h_sec "When to use it"; _h_txt "You need the logs on your jump host or laptop."
     _h_sec "You need";       _h_bul "Destination host, SSH user and port" "SSH password — or Enter to use your SSH key"
     _h_sec "Result"
     _h_txt "${GREEN}${S_OK}${RESET} \"Transfer OK: user@host:<folder>/<file>.tar.gz\""
     _h_sec "Tips"
     _h_tip "Installer .bin files are never included." \
            "No write access in the destination folder? /tmp is used instead."
     ;;
  k) _h_page "Clean artifacts" k
     _h_sec "What it does"
     _h_txt "Shows the leftover files of this tool (CVT / acropsh downloads, logs," \
            "temp folders) with their size, and deletes them after you confirm."
     _h_sec "When to use it"; _h_txt "After troubleshooting, to free disk space."
     _h_sec "Steps"
     _h_num "Check the list and the total size" \
            "Delete the leftovers? (Enter = Yes)" \
            "Delete the installer .bin too? (Enter = No, kept for reuse)"
     _h_sec "Result"
     _h_txt "${GREEN}${S_OK}${RESET} \"Cleanup completed — N item(s) removed, X MB freed\""
     _h_sec "Tips"
     _h_tip "A token file left by an interrupted install is always shredded." \
            "Reports (system_report_*, *.html), install logs and the audit log" \
            "  are kept. Only ~/acronis-installer/ and /tmp are looked at."
     ;;
  w) _h_page "Which feature should I use?"
     _h_sec "Find your situation"
     _h_guide() { ui_line "$(printf '%-40s' "$1") ${CYAN}${S_ARROW}${RESET} ${YELLOW}$2${RESET}  $3"; }
     _h_guide "New server, no agent yet"                 i "Install agent"
     _h_guide "Agent broken, keep the registration"      e "Reinstall agent"
     _h_guide "Move to another tenant / new token"       g "Re-register agent"
     _h_guide "Server retired"                           u "Uninstall agent"
     _h_guide "Backup failed / machine offline"          s "Check services"
     _h_guide "Not sure what is installed"               v "Check components"
     _h_guide "Agent misbehaves, need full diagnosis"    a "acropsh health check"
     _h_guide "Cannot register / firewall suspected"     c "CVT port checker"
     _h_guide "Backup stuck in the portal"               d "Backup traffic debug"
     _h_guide "Agent acts strange, need its logs"        l "Collect service logs"
     _h_guide "Support asks for a system report"         r "Collect sysinfo"
     _h_guide "Need the logs on another server"          t "Transfer outputs"
     _h_guide "Free disk space after troubleshooting"    k "Clean artifacts"
     ;;
  o) _h_page "Keys & settings"
     _h_sec "Keys"
     _h_txt "$(printf '%-16s' 'up / down, j / k') move" \
            "$(printf '%-16s' 'Enter')            select" \
            "$(printf '%-16s' 'letter')           jump straight to that item" \
            "$(printf '%-16s' 'y / n')            answer a Yes/No question" \
            "$(printf '%-16s' 'Esc')              cancel / go back (also q, except while typing text)"
     _h_sec "Settings (put them before the command)"
     _h_txt "$(printf '%-18s' 'ACRONIS_ASCII=1') plain ASCII symbols (old fonts, PuTTY boxes)" \
            "$(printf '%-18s' 'NO_COLOR=1') no colours" \
            "$(printf '%-18s' 'ACRONIS_MODE=cli') install without questions (automation)"
     _h_txt "${DIM}example: sudo ACRONIS_ASCII=1 ./installer-acronis.sh${RESET}" \
            "${DIM}cli mode variables: see the README on GitHub${RESET}"
     ;;
  f) _h_page "Files & contact"
     _h_sec "Where things are saved"
     _h_txt "$(printf '%-34s' '~/acronis-installer/') all logs, reports, installers" \
            "$(printf '%-34s' '~/acronis-installer/audit.log') every action of this tool" \
            "$(printf '%-34s' "$AUDIT_LOG") root copy"
     _h_sec "Need help?"
     _h_txt "${CYAN}ipunk.prasetyo@datacomm.co.id${RESET}" \
            "${CYAN}cloudoperation.engineer@datacomm.co.id${RESET}"
     ;;
  esac
  _h_end
}

HELP_TOPICS=(
  "w|Which feature should I use?|start here if unsure"
  "i|Install agent|put the agent on a new server"
  "u|Uninstall agent|remove the agent completely"
  "e|Reinstall agent|fix a broken agent, keep registration"
  "g|Re-register agent|new token or another tenant"
  "s|Check services|is the agent running?"
  "v|Check components|what is installed?"
  "a|acropsh health check|full official diagnosis"
  "c|CVT port checker|firewall / network ports"
  "r|Collect sysinfo|system report for support"
  "l|Collect service logs|agent logs + what looks wrong"
  "d|Backup traffic debug|backup stuck in the portal"
  "t|Transfer outputs|copy logs to another server"
  "k|Clean artifacts|remove leftover files"
  "o|Keys & settings|keyboard + ASCII / colour options"
  "f|Files & contact|where files are saved, who to ask"
  "q|Back to menu|"
)
HELP_LAST=0

show_help() {
  local sel key
  while :; do
    clear
    ui_intro "HELP" "Acronis Agent Tools v$VERSION"
    ui_line "${DIM}Pick a topic. Esc or q = back to the main menu.${RESET}"
    ui_select sel "What do you need help with?" "$HELP_LAST" "${HELP_TOPICS[@]}" || return 0
    HELP_LAST=$sel
    key=${HELP_TOPICS[$sel]%%|*}
    [[ $key == q ]] && return 0
    help_topic "$key"
  done
}

##############  CLEANUP  ######################
# Overwrites and removes a leftover token file. shred follows links, and the
# name can be swapped after find saw it. So shred gets the open file that
# _trust_open checked (regular, one link, of root or the user), never the name.
# In the output folder it must also be the file with that name in the real
# folder: it has one link, so it cannot be in another folder as well.
# Anything else is only unlinked. rm does not follow a link.
_shred_token() {   # file
  local rc=1
  TRUST_WHY=''
  if command -v shred >/dev/null 2>&1 && _trust_open "$1"; then
    if [[ $1 != "$OUT_DIR"/* ]] \
      || ( _enter "${1%/*}" && [[ $(stat -c '%d:%i' -- "./${1##*/}") == "$(stat -L -c '%d:%i' /proc/self/fd/9)" ]] ) 2>/dev/null; then
      shred /proc/self/fd/9 2>/dev/null; rc=$?
    else _no "its folder was replaced"; fi
    exec 9<&-
  fi
  _rm_item "$1" && return "$rc"
}
# Removes one item. In the output folder relative to the real, checked folder:
# the folder itself could have been swapped for a link to another one.
_rm_item() {   # path
  if [[ $1 == "$OUT_DIR"/* ]]; then
    ( _enter "${1%/*}" && rm -rf -- "./${1##*/}" ) 2>/dev/null
  else
    rm -rf -- "$1" 2>/dev/null
  fi
}
_show_path() { local f=${1/#$HOME/\~}; [[ $f == *[[:cntrl:]]* ]] && f=$(printf '%q' "$f"); printf '%s' "$f"; }
# NUL-separated stdin -> array. mapfile -d is missing in bash 4.2.
_read0() {   # ARRAY
  local _l _n=0
  while IFS= read -r -d '' _l; do printf -v "$1[$_n]" '%s' "$_l"; _n=$(( _n + 1 )); done
}

cleanup() {
  # 3.2.1: preview + confirm. Before, it deleted at once — including the
  # installer .bin the user chose to KEEP (breaks the local-installer reuse
  # of 3.1.0), removed installer-tmp/ and cvt_tool/ silently (not listed or
  # counted: "nothing to clean" while folders went away), and left a token
  # options-file from an interrupted install and acropsh_x_* folders behind.
  local -a junk=() bins=() toks=() all=()
  local f sz total=0 bin_total=0 ans del_bins=0 freed=0 tok_done=0
  local pat='-name cvt_*.log -o -name acropsh_*.log -o -name acropsh_*.zip -o -name acropsh.zip -o -name backup_traffic_*.log -o -name Linux64.zip -o -name installer-tmp-*'

  # 1. tool leftovers: ~/acronis-installer (files + temp folders), and the
  #    legacy /tmp locations of older versions (files only, narrow names)
  #    NUL-separated: a line break in a name would add an item of its own,
  #    which root would remove in the current folder.
  _read0 junk < <(
    { set -f
      find "$OUT_DIR" -maxdepth 1 -type f \( $pat \) -print0 2>/dev/null
      find /tmp -maxdepth 1 -type f \( $pat \) -print0 2>/dev/null
      find "$OUT_DIR" -maxdepth 1 -type d \( -name installer-tmp -o -name cvt_tool -o -name 'acropsh_x_*' \) -print0 2>/dev/null
      find "$OUT_DIR" -maxdepth 1 \( -name '.cvt_in.*' -o -name '.acronis-part.*' \) -print0 2>/dev/null
      # private copies left by kill -9: older than an hour, not in use, and
      # the session that made them (PID in the name) is gone
      find /var/lib -maxdepth 1 -type d -name 'acronis-installer.*.??????' -mmin +60 2>/dev/null \
        | while IFS= read -r f; do
            p=${f%.*}; _alive "${p##*.}" || _private_busy "$f" || printf '%s\0' "$f"
          done
    } | sort -zu)
  # 2. installer files — kept on purpose for reuse, so asked separately.
  #    /tmp is included because 2.x downloaded there; default answer is No,
  #    so a file the user put there is never deleted without a Yes.
  _read0 bins < <(find "$OUT_DIR" /tmp -maxdepth 1 -type f -name 'CyberProtect_AgentFor*.bin' -print0 2>/dev/null | sort -zu)

  # 0. a registration-token options-file left by an interrupted install
  #    (normally shredded at the end of the install or by the EXIT trap) is
  #    a secret on disk: always shredded, no question asked.
  #    Also in private folders, at any age, but never of a live session.
  _read0 toks < <(
    { find "$OUT_DIR" -maxdepth 2 -type f -name '.token-optfile*' -print0 2>/dev/null
      find /var/lib -maxdepth 2 -type f -path '/var/lib/acronis-installer.*.??????/.token-optfile' 2>/dev/null \
        | while IFS= read -r f; do
            p=${f%/*}; p=${p%.*}; _alive "${p##*.}" || _private_busy "${f%/*}" || printf '%s\0' "$f"
          done
    } | sort -zu)

  # Only ever a number: du also prints the name, and what comes after a line
  # break in it would be calculated, so a command in it would run.
  _cl_size() {
    local n
    n=$(du -sb -- "$1" 2>/dev/null | awk 'NR == 1 {print $1}')
    [[ $n =~ ^[0-9]+$ ]] || n=$(du -sk -- "$1" 2>/dev/null | awk 'NR == 1 {print $1 * 1024}')
    [[ $n =~ ^[0-9]+$ ]] && echo "$n" || echo 0
  }

  ui_section "Clean artifacts" "~/acronis-installer + legacy /tmp"
  for f in ${toks[@]+"${toks[@]}"}; do
    if _shred_token "$f"; then tok_done=$((tok_done + 1))
    elif [[ -e $f || -L $f ]]; then warn "Could not remove $(_show_path "$f")"
    else warn "Removed without overwriting it: $(_show_path "$f")${TRUST_WHY:+ ($TRUST_WHY)}"; fi
  done
  (( tok_done )) && ui_line "${YELLOW}${S_WARN}${RESET} shredded $tok_done leftover registration-token file(s) from an interrupted install"
  if (( ${#junk[@]} == 0 && ${#bins[@]} == 0 )); then
    (( tok_done )) && { ui_bar; success "${BOLD}Cleanup completed${RESET} — token file shredded, nothing else to clean"; pause; return 0; }
    ui_line "${DIM}nothing found${RESET}"
    ui_bar
    success "${BOLD}Cleanup completed${RESET} — nothing to clean, no leftover files found"
    pause; return 0
  fi

  if (( ${#junk[@]} )); then
    ui_line "${BOLD}Leftovers${RESET} ${DIM}(logs, downloads, temp folders)${RESET}"
    for f in "${junk[@]}"; do
      sz=$(_cl_size "$f"); total=$((total + ${sz:-0}))
      ui_line "  $(printf '%8s' "$(_ui_human "${sz:-0}")")  $(_show_path "$f")$([[ -d $f ]] && echo /)"
    done
    ui_line "  ${DIM}$(printf '%8s' "$(_ui_human "$total")")  total, ${#junk[@]} item(s)${RESET}"
  fi
  if (( ${#bins[@]} )); then
    ui_line "${BOLD}Installer files${RESET} ${DIM}(kept for reuse by Install / Reinstall)${RESET}"
    for f in "${bins[@]}"; do
      sz=$(_cl_size "$f"); bin_total=$((bin_total + ${sz:-0}))
      ui_line "  $(printf '%8s' "$(_ui_human "${sz:-0}")")  $(_show_path "$f")"
    done
  fi

  # confirmations
  if (( ${#junk[@]} )); then
    ui_confirm ans "Delete the ${#junk[@]} leftover item(s) ($(_ui_human "$total"))?" y || ans=n
    [[ $ans == y ]] || junk=()
  fi
  if (( ${#bins[@]} )); then
    ui_confirm ans "Delete ${#bins[@]} installer file(s) too ($(_ui_human "$bin_total"))? Next install downloads again" n || ans=n
    [[ $ans == y ]] && del_bins=1
  fi
  all=(${junk[@]+"${junk[@]}"})
  (( del_bins )) && all+=("${bins[@]}")
  if (( ${#all[@]} == 0 )); then
    ui_bar
    info "Cleanup cancelled — nothing was deleted."
    pause; return 0
  fi

  # delete
  local ok=0 failed=0
  for f in "${all[@]}"; do
    sz=$(_cl_size "$f")
    _rm_item "$f"
    if [[ -e $f || -p $f ]]; then
      failed=$((failed + 1)); ui_line "${RED}${S_CROSS}${RESET} could not remove $(_show_path "$f")"
    else
      ok=$((ok + 1)); freed=$((freed + ${sz:-0})); ui_line "${DIM}${S_CHECK} removed $(_show_path "$f")${RESET}"
    fi
  done
  (( ${#bins[@]} && ! del_bins )) && ui_line "${DIM}installer kept: ${#bins[@]} file(s)${RESET}"
  audit "CLEANUP: removed=$ok failed=$failed freed=$freed bins_deleted=$del_bins"

  ui_bar
  if (( failed )); then
    warn "${BOLD}Cleanup finished with errors${RESET} — $ok item(s) removed, $failed could not be removed (run as root?)"
  else
    success "${BOLD}Cleanup completed${RESET} — $ok item(s) removed, $(_ui_human "$freed") freed"
  fi
  pause
}

##############  UNZIP HELPER  #################
check_and_install_unzip() {
  local PATH=$SYS_PATH
  command -v unzip >/dev/null 2>&1 && return 0
  warn "unzip not found — installing ..."
  if   command -v apt-get >/dev/null 2>&1; then run_bg "Installing unzip (apt)" bash -c 'apt-get update -qq && apt-get install -y -qq unzip >/dev/null 2>&1'
  elif command -v dnf     >/dev/null 2>&1; then run_bg "Installing unzip (dnf)" bash -c 'dnf install -y -q unzip >/dev/null 2>&1'
  elif command -v yum     >/dev/null 2>&1; then run_bg "Installing unzip (yum)" bash -c 'yum install -y -q unzip >/dev/null 2>&1'
  elif command -v zypper  >/dev/null 2>&1; then run_bg "Installing unzip (zypper)" bash -c 'zypper -n -q install unzip >/dev/null 2>&1'
  else error "No supported package manager"; return 1
  fi
}

##############  MANUAL INSTALL  ############
# 2.9.1: manual mode = guided download + installer's own interactive TUI.
manual_install() {
  _need_keys || return 1   # also with ACRONIS_BIN: the wizard would take piped answers
  local BIN_HINT=${ACRONIS_BIN:-}
  if [[ -n $BIN_HINT && -f $BIN_HINT ]]; then
    info "Using provided .bin: $BIN_HINT (ACRONIS_BIN)"
    local rc
    _trusted_copy "$BIN_HINT" ask I_RUN 1; rc=$?
    if (( rc == 2 )); then warn "Cancelled — the file was not run"; return 1; fi
    if (( rc != 0 )); then
      error "Installer refused: $BIN_HINT"
      ui_line "reason: $TRUST_WHY"
      trust_hint
      audit "manual mode: refused $BIN_HINT ($TRUST_WHY)"
      return 1
    fi
    [[ -x $I_RUN ]] || { error "Cannot run programs from /var/lib (mounted noexec?)"; return 1; }
    _installer_ok "$I_RUN" || { _bin_refused "$BIN_HINT"; drop_run_copy; return 1; }
    audit "manual mode: direct .bin $BIN_HINT"
    I_SECRET=${ACRONIS_TOKEN:-}; unset ACRONIS_TOKEN
    _vlog_mark
    _vendor_tty; rc=$?
    _save_run_files
    drop_run_copy
    return "$rc"
  fi
  MODE=manual
  install_agent
}

##############  MAIN  #######################
# usage:
#   sudo ./installer-acronis.sh                                  (menu)
#   ACRONIS_MODE=cli ACRONIS_TOKEN=xxx [options] sudo -E ./installer-acronis.sh
#   ACRONIS_MODE=manual [ACRONIS_BIN=/path/to/downloaded.bin] sudo -E ./installer-acronis.sh
# options:
#   ACRONIS_PORTAL    1 = Datacomm preset | full https:// download-base URL (default 1)
#   ACRONIS_RAIN      reg-server override -C (only with URL portal)
#   ACRONIS_VERSION   exact version | latest (default latest)
#   ACRONIS_COMPONENT component id e.g. AgentForProxmox (default standard)
#   ACRONIS_DEBUG     1 = installer -d verbose
#   ACRONIS_KEEP_BIN  1 = keep downloaded .bin (default delete)
#   ACRONIS_BIN       cli: path to a local agent .bin (skips the portal download)
#   ACRONIS_ASCII     1 = ASCII-only symbols (old fonts / serial consoles)
#   NO_COLOR          any value = no colours
if [[ $MODE == manual ]]; then
  ui_intro "ACRONIS AGENT TOOLS" "v$VERSION ${S_DOT} manual install"
  manual_install
  exit $?
fi

if [[ $MODE == cli ]]; then
  ui_intro "ACRONIS AGENT TOOLS" "v$VERSION ${S_DOT} cli install"
  if install_agent; then
    audit "cli install: OK"
    exit 0
  else
    audit "cli install: FAILED"
    exit 1
  fi
fi

##############  MAIN LOOP  ####################
while true; do
  show_main_menu
  (( NO_KEYS )) && exit 1
done
