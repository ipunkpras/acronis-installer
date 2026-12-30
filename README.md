<div align="center">

# 🛡️ Acronis Cyber Protect Agent — AIO Installer

**One script. Every agent task. Zero guesswork.**

Interactive, menu-driven Bash tool to install, uninstall, verify, and
troubleshoot the Acronis Cyber Protect Agent on any Linux host —
built for the Datacomm Cloud Business backup portal
(`cloudbackup.datacomm.co.id`).

[![Version](https://img.shields.io/badge/version-3.4.0-blue.svg)](./installer-acronis.sh)
[![Bash](https://img.shields.io/badge/bash-4%2B-green.svg)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/platform-Linux-lightgrey.svg)](#-requirements)
[![License](https://img.shields.io/badge/portal-Datacomm%20BaaS-orange.svg)](http://cloudbackup.datacomm.co.id)

**Quick start →** `cd ~ && curl -fsSLO https://raw.githubusercontent.com/ipunkpras/acronis-installer/main/installer-acronis.sh && sudo bash ./installer-acronis.sh`

</div>

---

## ✨ Features

| | Feature | What it does |
|---|---|---|
| 🧭 | **Interactive menu** | Arrow-key menu + one-letter shortcuts, Clack-style prompts — no flags to memorize |
| 🔄 | **Dynamic installer picker** | Reuses an installer already on the machine, or fetches live version & installer lists from the Datacomm BaaS portal |
| ♻️ | **Reinstall** | Remove + install again while keeping config, logs & portal registration |
| 🔑 | **Re-register** | New token / other tenant or portal without reinstalling — official Acronis `RegisterAgent` steps |
| 🔎 | **Smart filter** | Keyword-filter the installer list (e.g. `cyber`, `linux`) before downloading |
| 📊 | **Validated downloads** | Real progress bar, exit-code + size check, atomic `.tmp → move` |
| ⚙️ | **Robust install** | Live output, 30 s heartbeat, real exit code — no fake “completed” |
| 🩺 | **Built-in diagnostics** | CVT (MSP Port Checker) + acropsh health check, downloaded on demand |
| 📜 | **Service log collector** | Agent logs of a time range + on-screen findings (stopped services, ERROR lines, snapapi, disk, clock) in one `.tar.gz` |
| 🔒 | **Password-safe CVT** | Password input is hidden — never echoed to screen or shell history |
| 🧹 | **Safe cleanup** | Removes only this tool’s temp files — never touches unrelated `/tmp` data |

---

## 📦 Menu Overview

```
┌   ACRONIS AGENT TOOLS   v3.4.0
│  Acronis Cyber Protect agent toolkit · dcloud.co.id · updated Dec 2026
│
│  ➜  Host     web01 · 10.0.0.5
│  ➜  Agent    ● running  acronis_mms · v25.1.456
│  ➜  Portal   ● reachable  https://cloudbackup.datacomm.co.id
│  ➜  Mon 14 Dec 2026 10:22 WIB · ready in 41 ms
│
◆  What do you want to do?
│  ● i Install agent          guided multi-portal install
│  ○ u Uninstall agent        remove agent completely (yes/no)
│  ○ e Reinstall agent        keep config & registration, install again
│  ○ g Re-register agent      new token / other tenant, no reinstall
│  ○ s Check services         service status + health verdict
│  ○ v Check components       inventory installed components
│  ○ a acropsh health check   official Acronis health check
│  ○ c CVT port checker       MSP ports to the portal
│  ○ r Collect sysinfo        official system report (KB)
│  ○ l Collect service logs   agent logs + anomaly summary
│  ○ d Backup traffic debug   live RX/TX monitor for stuck backups
│  ○ t Transfer outputs       send logs + reports via SCP
│  ○ k Clean artifacts        remove leftover tool files
│  ○ h Help                   guide per feature + contacts
│  ○ q Exit                   quit to the shell
└  up/down move · enter select · esc cancel
```

Navigate with **↑/↓** (or `j`/`k`), **Enter** to select, or press the **yellow shortcut letter** to jump straight in. **Esc** or Ctrl-D cancels any prompt; **q** too, except while you type text.
Prompts follow the [Clack](https://github.com/bombshell-dev/clack) look: `◆` active, `◇` answered, `▲` warning, `■` error/cancelled.
Old fonts / serial consoles: `ACRONIS_ASCII=1` switches to plain ASCII symbols. `NO_COLOR=1` (or piping the output) disables colours.

<details>
<summary>📖 <b>Menu details</b> — what each option does</summary>

Every option is reached with the arrow keys + Enter, or directly with its shortcut letter.

### Install agent `(i)`
1. **Installer source** — the tool looks for an agent installer already on the machine (`*AgentFor*Linux*.bin` in `~/acronis-installer/` and the folder you started the script from; newest first). `/tmp` is not searched. See *Which local files are accepted* below. If one is found you choose: **use the local file** (no portal, no download) or **Download from portal**. If none is found it goes straight to the download.
2. *Download only:* pick the **portal** (Datacomm preset, or a custom `https://` download-base URL + optional `-C` registration server).
3. *Download only:* the version list is fetched live — pick one (newest first, marked *latest*).
4. *Download only:* installer file is **auto-selected by OS architecture** (`uname -m`) — falls back to a keyword filter + list on unsupported arch. Then it is downloaded (validated, progress bar).
5. Enter your **Registration Token** — input is masked (`•••`), and the token goes into a mode-600 options-file (never visible in `ps`, shredded after install or on Ctrl-C).
6. Pick an optional component (standard agent is the default), and whether to enable the installer debug log.
7. Install with live output + a heartbeat every 30 s, verify `acronis_mms` is active, then offer to delete the installer file.

**Which local files are accepted** (also for `ACRONIS_BIN`): the tool trusts root and the user who ran `sudo` or plain `su`, nobody else.
* Owned by root: accepted. Put it there with `sudo cp` **under a new name**: copying over an existing file keeps its old owner. Or run `sudo chown root <file>`.
* Owned by you, the user who ran `sudo` or `su`: never preselected. You see its name, owner, size and SHA-256 and must type `yes` (anything else means No). In `cli` mode it is refused.
* Refused: files of other users, symlinks, extra hard links, files that a group or others can write to, and folders that are symlinks, world-writable or owned by another user. A group-writable folder only gives a warning. `ACRONIS_BIN` may point to a root-owned file in `/tmp`.

**With `su`:** plain `su` keeps your user name, so the tool uses `~/acronis-installer` in *your* home and the rules above apply to you, as with `sudo`. `su -` is a full root login: the tool uses `/root/acronis-installer`, and only files and folders of root are accepted.

**Folder links:** the last folder of a path may not be a symlink. A symlink that belongs to root is accepted higher up in the path and when written as `folder/.`. If you start the tool inside such a folder, `ACRONIS_BIN=./file` is accepted, and so is a bare file name in `manual` mode; a bare name in `cli` mode and the menu search are refused. The real folder and file behind it are always checked.

Root runs everything from a private folder `/var/lib/acronis-installer.<PID>.*/` (root-owned, `0700`), so nothing it executes can be swapped after the check. This covers the whole chain, not only the `.bin`: the Acronis wrapper extracts the real installer and its libraries into `HOME`, and unpacks its packages into the temp dir, all of which are pointed inside the private folder (`HOME`, `TMPDIR` and `--tmp-dir`), checked again right before the program starts. **A downloaded installer is written straight into this private folder too** and run from there; `~/acronis-installer/` only receives a non-executable copy for reuse. This does not prove that Acronis made the file, see *How far a download can be trusted* in the changelog.

Because the whole installer chain is staged under `/var/lib`, an install needs roughly **2 × the installer size + 200 MB** free there (about 2.6 GB for the current agent). The tool checks this before it downloads anything and, on **Reinstall**, again before the old agent is removed, and stops with a clear message if the space is short. Concurrent sessions each get their own private folder and never share a path. `/var/lib` must not be mounted `noexec`.

A local file whose name does not match this machine's architecture triggers a warning and a "Use it anyway?" question.

After a run, for troubleshooting, the tool copies the vendor log (`/var/log/trueimage-setup.log`) and any small `.log`/`.txt`/`.xml` files the installer left in the temp dir back into `~/acronis-installer/` as non-executable files owned by the invoking user. These copies are scanned and any registration token or password is replaced with `[removed]`; the token options-file itself is never copied.

> 📄 Install log + downloaded installer copy + vendor log: `~/acronis-installer/` (per user); complete install log: `/var/log/acronis-install-*.log` (root)
> ⏱️ APT prerequisite phase can take 10–30 min — do **not** Ctrl-C: that stops the installer halfway.
> 🔌 **Over SSH, start the tool in `tmux` or `screen`: a lost session stops the install.** See *Long installs over SSH* below.

**Long installs over SSH:** when the connection drops, the tool stops the installer and cleans up, and a reinstall can then leave the machine without an agent. In `tmux` or `screen` the install goes on and you can come back to it:

```bash
tmux new -s acronis          # later: tmux attach -t acronis
sudo bash ./installer-acronis.sh
```

Without them, use `cli` mode in a root shell (`sudo -i`) with `nohup` or `setsid`, which also outlive the session:

```bash
export ACRONIS_MODE=cli ACRONIS_TOKEN=XXXX-XXXX-XXXX
nohup bash /path/to/installer-acronis.sh > /root/acronis-install.out 2>&1 < /dev/null &
# or: setsid bash /path/to/installer-acronis.sh > /root/acronis-install.out 2>&1 < /dev/null &
```

### Uninstall agent `(u)`
Shows the service summary, then **one Yes/No confirmation**. Yes = **full removal**: agent, config, logs and registration.
Runs Acronis’ own uninstaller (`-a`), then verifies that `acronis_mms` is stopped and the agent files are gone, and ends with a clear result: **Uninstall completed**, *traces remain* (reboot may be required) or **Uninstall FAILED**.
Want to keep config & registration? Use **Reinstall agent** instead.

### Reinstall agent `(e)`
For a broken or outdated agent that should stay registered in the portal. One **Yes/No** confirmation, then:
1. The new installer is prepared **first** — same "Installer source" step as Install (local file or download), component and debug choice. The registration token is **optional** (Enter = keep the existing registration).
   It is checked (format, completeness, CPU) and test-started before anything is removed.
2. Only then the agent is removed with `--no-purge` — `/opt/acronis` config, logs and portal registration stay on disk.
3. The agent is installed again.

Cancelling (Esc) before step 2 leaves the current agent untouched. If the new install fails after the removal, the tool says so — config & registration are still on disk, run Install agent again once the cause is fixed.

### Re-register agent `(g)`
Registers the installed agent again with a new token — to move the machine to another customer / tenant or portal, or when it shows offline / unregistered or was deleted in the portal. The agent is **not** reinstalled. Steps follow the official Acronis documentation ([Registering workloads by using a registration token](https://www.acronis.com/en/support/documentation/CyberProtectionService/registering-workloads-registration-token-cli.html), [Unregistering workloads](https://www.acronis.com/en/support/documentation/CyberProtectionService/unregistering-workloads-cli.html), [KB 67492](https://kb.acronis.com/content/67492)):
1. **Portal** — Datacomm preset or the exact data center address (`https://host`, the URL you see after logging in).
2. **Registration token** — hidden input, format `XXXX-XXXX-XXXX` checked. Generate it in the portal: *Devices > All devices > Add > Registration token > Generate* (select the customer tenant first; default lifetime 3 days).
3. One **Yes/No** confirmation.
4. `RegisterAgent -o unregister` (on failure you can choose to continue), then `RegisterAgent -o register -t cloud -a <address> --token <token>`.
5. Verification (exit code, `acronis_mms`) and a final verdict: **Re-register completed — registered to …** or **Re-register FAILED**. Apply a protection plan in the portal if the token did not include one.

The token is never written to the logs or the audit trail. `RegisterAgent` only accepts it as an argument, so it is visible in `ps` for the few seconds the command runs.

### Check services `(s)`
Active/inactive status for `aakore`, `acronis_mms`, `acronis_schedule`, `acronis_kmod_service` + a health verdict.

### Check components `(v)`
Agent version, registered agents with versions, feature directories under `/usr/lib/Acronis`, and snapapi kernel module state.

### acropsh health check `(a)`
Downloads and runs the official Acronis Linux agent health check (`main.py` / `linuxAgentChecks.py`). The download is unpacked and run **inside a private `/var/lib/acronis-installer.*` folder** (root-owned, `0700`), never from the user workspace, so its scripts cannot be swapped before root runs them. The HTML report is then copied to `~/acronis-installer/` (chmod 644, owned by you). If the SharePoint link fails, download the zip in a browser, copy it with
`sudo cp <zip> ~/acronis-installer/acropsh.zip` (remove an old `acropsh.zip` first) and rerun. It is checked like a local installer (see *Which local files are accepted*), always needs a typed `yes`, and its verified copy runs in the same private folder. `/tmp/acropsh.zip` is no longer used. The manual zip is kept for later runs. Needs `python3`.

### CVT port checker `(c)`
Downloads and runs the **MSP Port Checker** to verify every required port to `cloudbackup.datacomm.co.id`. The download, the program, the password pipe and the raw output all stay **inside a private `/var/lib/acronis-installer.*` folder** (root-owned, `0700`); the program is never run from the user workspace.
You enter your portal login; the password is **masked** and relayed through the private pipe. 2FA OTP prompts are relayed to the tool. The result log is copied to `~/acronis-installer/` with any password or token redacted.

> 📄 Result log: `~/acronis-installer/cvt_<HOSTNAME>_<DATE>.log`

### Collect sysinfo `(r)`
Official Acronis system report (`systeminfo` binary, `acrocmd sysinfo` fallback for older agents), copied to
`~/acronis-installer/system_report_<timestamp>/`. Only a report created by *this* run counts as success.

### Collect service logs `(l)`
Fast, time-limited log bundle for our own troubleshooting when the agent behaves oddly (for Acronis support use **Collect sysinfo**).
1. **Time range** — 24 hours, **3 days** (default), 7 days or all logs.
2. **Collect** — every source that does not exist is skipped and shown as *not found*:
   * Acronis log files changed in the range (incl. rotated) from the folders in the Acronis KB [*Acronis Cyber Protect log locations*](https://care.acronis.com/s/article/60371-Acronis-Cyber-Backup-12-5-logs-locations?language=en_US): `/var/lib/Acronis/BackupAndRecovery/MMS/` (`mms.*.log`, `zmq_client_sessions.*.log`), `/var/lib/Acronis/ServiceProcess/logs/`, `/var/log/Acronis/`, `/opt/acronis/`
   * `systemctl status` + `journalctl` of `aakore`, `acronis_mms`, `acronis_schedule`, `acronis_kmod_service`
   * kernel: `uname`, snapapi module (`lsmod`, `dkms status`) and snapapi kernel messages
   * system: OS release, disk (`/`, `/var`, `/tmp`), memory, uptime, time sync, portal reachability (443)
   * this tool's install logs + audit log
3. **Findings** on screen: stopped services, snapapi not loaded, portal unreachable, `/var` under 1 GB free, clock not NTP-synchronized, and ERROR/FATAL line counts per log file.
4. **Package** — `~/acronis-installer/service_logs_<host>_<timestamp>.tar.gz` with a `SUMMARY.txt` (findings + the last error lines). Max 200 MB of logs; a log above 50 MB keeps its last 50 MB. The token options-file is never included. Send it with **Transfer outputs**.

### Backup traffic debug `(d)`
Lists the Acronis agent's connections to the cloud (peer + process: `mms`/`aakore` to ports 443, 8443, 44445, 55556, 7770–7800 or the portal IPs — unrelated HTTPS is ignored), then live RX/TX on the default-route NIC with the agent connection count; press `q` for a verdict (healthy / upload stalled / no connection).

### Transfer outputs `(t)`
Bundles logs + reports (incl. `service_logs_*.tar.gz`) into one tarball and sends it via SCP (password via native `SSH_ASKPASS`, or SSH key).
Default destination is `acronis-collected` in the remote user's home. Installer `.bin` files are never included.

### Clean artifacts `(k)`
Lists the leftover files of this tool with their size — `cvt_*.log`, `acropsh_*.log/zip`, `acropsh.zip`, `backup_traffic_*.log`, `Linux64.zip`, temp folders `installer-tmp/`, `cvt_tool/`, `acropsh_x_*/` — in `~/acronis-installer/` and legacy `/tmp`, plus private copies in `/var/lib/acronis-installer.*` left by a killed run (older than an hour, session ended, not in use), then asks **Delete the leftovers?** (default Yes). Kept `CyberProtect_AgentFor*.bin` installers are asked separately (**default No** — kept so Install / Reinstall can reuse them). A registration-token file left by an interrupted install is always shredded. Ends with `Cleanup completed — N item(s) removed, X freed`. Reports, install logs and the audit log are never touched.

### Help `(h)` · Exit `(q)`
Built-in guide: pick a topic from a one-screen list (same letters as the menu). Every feature has a short page — **What it does · When to use it · You need · Steps · Result & files · Tips**. Not sure where to start? **Which feature should I use?** maps a situation (e.g. "backup stuck in the portal") to the right feature. Also: **Keys & settings** and **Files & contact**. `Esc`/`q` back to the menu · `q` in the menu quits to the shell.

</details>

---

## 🚀 Usage

### Download and run (recommended — no git clone)

Download the script to a file in your home folder, look at it if you like, then start it in a terminal:

```bash
cd ~
curl -fsSLO https://raw.githubusercontent.com/ipunkpras/acronis-installer/main/installer-acronis.sh
less ./installer-acronis.sh          # optional: read it before root runs it
sudo bash ./installer-acronis.sh
```

Without `curl`, download it with `wget` instead:

```bash
wget -O installer-acronis.sh https://raw.githubusercontent.com/ipunkpras/acronis-installer/main/installer-acronis.sh
```

If the download shows an error, do not start the file; download it again.

> The old one-liner `sudo bash -c "$(curl ...)"` no longer works: the script is larger than the 128 KB that Linux allows for one argument (*Argument list too long*). Do not pipe the download into `bash` either: the tool then has no keyboard for its questions.

Pin to the current release instead of `main`:

```bash
curl -fsSLO https://raw.githubusercontent.com/ipunkpras/acronis-installer/v3.4.0/installer-acronis.sh
```

With `wget`: `wget -O installer-acronis.sh` and the same address. See [Releases](../../tags) for all tags.

After downloading, verify you actually run the version you expect:

```bash
grep -m1 'VERSION=' installer-acronis.sh
# readonly VERSION="3.4.0"
```

### From a clone

```bash
git clone https://github.com/ipunkpras/acronis-installer.git
cd acronis-installer
sudo bash installer-acronis.sh
```

### Install modes

The Install Agent action has three modes, selected with `ACRONIS_MODE`:

| Mode | What it does | When to use |
|---|---|---|
| `gui` (default) | Guided prompts (portal, version, token), then unattended install (`-a`) | Normal interactive use |
| `manual` | Needs a terminal. Same guided prompts, then runs the installer's **own interactive setup wizard** (component checklist, F12 descriptions, Tab/Space) | When you want to pick components yourself in Acronis' native TUI |
| `cli` | **Zero prompts**, only installs — all input via env vars, machine-readable exit codes | Ansible / CI / JumpServer automation |

#### Manual mode — Acronis' own setup wizard

```bash
ACRONIS_MODE=manual sudo -E bash ./installer-acronis.sh
```

- Guided flow stays interactive (portal → version → architecture auto-select → download with progress bar → token)
- Token still goes into a mode-600 options-file (never visible in `ps`)
- The installer then runs **without `-a`**, so Acronis' wizard appears: tick components with `Space`, descriptions with `F12`, navigate with `Tab`

Already have the `.bin` downloaded? The guided flow offers it in the "Installer source" step, or run its wizard directly, skipping the guided flow:

```bash
ACRONIS_MODE=manual ACRONIS_BIN=~/acronis-installer/CyberProtect_AgentForLinux_x86_64.bin sudo -E bash ./installer-acronis.sh
```

#### CLI mode — headless automation

```bash
ACRONIS_MODE=cli ACRONIS_TOKEN=0C14-XXXX-XXXX \
  [ACRONIS_PORTAL=1] [ACRONIS_VERSION=latest] [ACRONIS_COMPONENT=] \
  [ACRONIS_DEBUG=1] [ACRONIS_KEEP_BIN=1] [ACRONIS_BIN=/path/agent.bin] \
  sudo -E bash ./installer-acronis.sh
```

| Env var | Meaning | Default |
|---|---|---|
| `ACRONIS_TOKEN` | Registration token (**required in cli mode**) | — |
| `ACRONIS_PORTAL` | `1` = Datacomm preset, or a full download-base URL (`https://` only) | `1` |
| `ACRONIS_RAIN` | `-C` registration-server override (custom portals) | .bin built-in |
| `ACRONIS_VERSION` | Exact version, or `latest` | `latest` |
| `ACRONIS_COMPONENT` | e.g. `AgentForProxmox` | standard agent |
| `ACRONIS_DEBUG` | `1` = installer `-d` verbose log | off |
| `ACRONIS_KEEP_BIN` | `1` = keep the downloaded `.bin` | delete |
| `ACRONIS_BIN` | Path to a local agent `.bin` — skips the portal download (never deleted afterwards). In `cli` mode the file **must belong to root** and is refused otherwise | download |
| `ACRONIS_ASCII` | `1` = plain ASCII symbols (old fonts / serial consoles), any mode | off |
| `NO_COLOR` | any value = no colours (also automatic when output is piped) | colours on |

Behavior: missing token / unknown version / bad component → clean error message and `exit 1` — it never blocks waiting for a prompt. Success ends `exit 0`. Ansible example:

```yaml
- name: Install Acronis agent (unattended)
  ansible.builtin.shell: |
    ACRONIS_MODE=cli ACRONIS_TOKEN={{ token }} ACRONIS_VERSION=latest \
      bash ./installer-acronis.sh
  args:
    chdir: /root/acronis-installer
  register: acronis
  failed_when: acronis.rc != 0
```

> `sudo -E` (or `sudo -E env ACRONIS_...=...`) is required: plain `sudo` strips env vars, so the script would fall back to GUI mode. Without a terminal it then stops with exit code 1. Do not pipe answers into the tool (`yes | ...`): `gui` and `manual` mode refuse them, `cli` mode asks nothing.
>
> **`cli` mode only installs.** *Uninstall*, *Reinstall* and *Re-register* need a terminal; there is no unattended form.

---

## 📋 Requirements

| Requirement | Detail |
|---|---|
| **OS** | Any modern Linux — Ubuntu, Debian, RHEL, Rocky, AlmaLinux, CentOS, SLES |
| **Privileges** | root (`sudo`) — the script self-checks and exits otherwise |
| **Network** | Outbound internet to the Datacomm portal + Acronis support downloads |
| **Packages** | `wget` + `curl`; `unzip` is auto-installed if missing; `python3` only for acropsh |
| **Terminal** | UTF-8 terminal for the Clack-style symbols — otherwise run with `ACRONIS_ASCII=1` |
| **Credentials** | Acronis account on the Datacomm BaaS portal (login + registration token) |

---

## 🗺️ Changelog

Format: [Semantic Versioning](https://semver.org) `MAJOR.MINOR.PATCH`

<details><summary><b>Unreleased</b> — SECURITY: untrusted files are no longer run or packed as root</summary>

* **Quick start**: the one-liner `sudo bash -c "$(curl ...)"` failed with *Argument list too long*, because the script is now larger than 128 KB. This README now downloads the script to a file first, and its examples start it with `bash`, so the file does not have to be executable.
* **Installer**: `/tmp` is no longer searched. A local installer or `ACRONIS_BIN` must pass an ownership and permission check and runs from a verified private copy in `/var/lib/acronis-installer.*`. A file that belongs to the user who ran `sudo` or plain `su` needs a Yes (default No). In `cli` mode `ACRONIS_BIN` must belong to root.
* **Installer, whole chain in the trusted folder (P1)**: the Acronis wrapper extracts the real installer to `HOME`, which then loads its libraries from `HOME` and unpacks packages into the temp dir — all of which the invoking user can write to. A single launcher now runs every installer call (component list, manual wizard, unattended, direct `ACRONIS_BIN`) with `HOME`, `TMPDIR` and `--tmp-dir` inside the private `/var/lib` folder and a fixed system `PATH`, re-checking that the folder is root-owned `0700` right before each start. **Downloads are written straight into that folder** and run from there; `~/acronis-installer/` only gets a non-executable copy. Needs ≈ 2 × the installer size + 200 MB free in `/var/lib`, checked before the download and, on Reinstall, before the old agent is removed. The vendor log and small installer text files are copied back to `~/acronis-installer/` with any token/password redacted; the token options-file is never copied. A new workspace is created owned by the invoking user; an existing one is left untouched.
* **Clean artifacts**: also lists private copies in `/var/lib/acronis-installer.*` left by a killed run, and shreds a leftover token options-file inside a dead session's private folder.
* **acropsh**: `/tmp/acropsh.zip` is no longer used. `~/acronis-installer/acropsh.zip` gets the same check and always needs a Yes (default No).
* **Transfer outputs**: packs only files from `~/acronis-installer/`; old acropsh reports in `/tmp` are no longer collected. File names with spaces, quotes or a leading `-` are kept and can never act as `tar` options. If packing fails, nothing is sent.
* **acropsh / CVT (P1)**: both now download, unpack and run entirely inside a private `/var/lib/acronis-installer.*` folder (root, `0700`), never from `~/acronis-installer/`, so their code cannot be swapped before root runs it. The CVT download is validated and the password pipe moved into that folder; the acropsh report and CVT log are copied back with any token/password redacted. The manually saved `acropsh.zip` is still accepted (checked, Yes required) and kept.
* **Downloads (H-1)**: `curl` and `wget` run as root, but with `sudo -E` on Debian / Ubuntu they still read the invoking user's `~/.curlrc` / `~/.wgetrc`, which could make them write any file. All downloads (installer, size check, portal pages, acropsh, CVT) now ignore those config files, use root's `HOME` and get only a short list of variables. The proxy variables (`http_proxy`, `https_proxy`, `all_proxy`, `no_proxy`) still work. `CURL_CA_BUNDLE`, `SSL_CERT_FILE` and similar no longer do: add a private CA to the system's trust store instead. Proxy settings in `~/.curlrc`, `/root/.wgetrc` or `/etc/wgetrc` are no longer read either: use the variables.
* **Copied logs (F-2)**: the redaction now also covers `TOKEN=` / `PASSWORD=` in any case, `passwd` and `passphrase`, `Authorization:` headers, XML elements and attributes, `password is …`, and quoted values with spaces as a whole. Lines without a secret are copied byte for byte. A password with spaces and *without* quotes is only recognised up to its first space, unless it is the one entered in this session.
* **Copied logs, more forms (R-5)**: values after `secret`, `client_secret`, `secret_key`, `api_key`, `access_key`, `pass` and `pwd` (any case, also `apiKey`, `X-Api-Key:`, `DB_PASS=`, `--secret x`, XML and JSON), the word after `Bearer` without `Authorization`, and the password in `user:password@host`, with or without `https://`, were copied as they are. They are now replaced by `[removed]`. A value that starts with a word like `no` (`password: no abc`) was taken for a status; now the rest of that line is removed. A `>` later in the line no longer hides a password from the filter.
  * Words such as `bypass=1`, `PWD=/root`, `Bearer realm=...`, `mailto:` addresses and ports stay. A few harmless values are removed as well, for example in `pass: 5` or `token: not found in config`. The installer's own log, `/var/log/trueimage-setup.log`, is not changed.
  * Not recognised: a value that starts with a status word and goes on after a comma, a full stop or with `name=` (`password: no, abc`), or that follows `password is` (`password is no abc`); `user:/password@host`, where the password looks like a path; and a secret without any of these names next to it.
* **cli mode (F-3)**: `ACRONIS_TOKEN` is taken out of the environment at the start, so no program started by this tool inherits it, neither the helpers that run as the invoking user nor the Acronis installer, which gets the token only through the options-file. Most other variables passed with `sudo -E` still reach the Acronis installer (exceptions: R-1, M6-1 and F1 below): which of them it needs (locale, `TERM`, proxy) is not known. The token also stays in the environment of your own shell and of `sudo`: `unset ACRONIS_TOKEN` afterwards.
* **Variables of the user (R-1)**: with `sudo -E` and plain `su`, variables such as `APT_CONFIG`, `RPM_CONFIGDIR`, `PYTHONWARNINGS`, `TAR_OPTIONS` or `DBUS_SYSTEM_BUS_ADDRESS` could make a program that root starts run a command of the user. The tool now removes the known ones at the start (loaders and shells, package managers, Python / Perl, archivers, pagers, systemd / D-Bus, TLS, GnuPG / SSH helpers, `make`) and uses root's `HOME`. This is a **deny-list**, so it can miss a name; the next point covers that for the programs of this tool.
* **Variables of the user, allow-list (R-1a)**: names that the deny-list missed (`GIO_EXTRA_MODULES`, `SASL_PATH`, `GPGME_DEBUG`, `NSPR_LOG_FILE`, `URLGRABBER_DEBUG`, …) could still make root load a library of the user or write a file. Of the variables that bash knows, the programs that this tool starts itself (package managers, `rpm` / `dpkg` queries, `tar`, `unzip`, `systemctl`, acropsh, CVT, the uninstall and registration tools of an installed agent, …) now inherit only `PATH`, `HOME=/root`, `TERM`, the locale (`LANG`, `LC_*`) and the proxy variables. Installing `unzip` also uses a fixed system `PATH`. `ssh` / `scp` in *Transfer outputs* also get `SSH_AUTH_SOCK`, so that keys in your agent still work. `TZ`, `TMPDIR` and `LANGUAGE` no longer reach these programs, so times in the logs are in the system's time zone. Bash cannot hold back variables whose name is not valid in bash (`a.b`).
  * **The Acronis installer itself is the exception**, together with the `env` command that starts it: with `sudo -E` or plain `su` it still gets every variable that is not on the deny-list (R-1) or in the lists of M6-1 and F1 below, because it is not known which ones it needs. Whether the `apt` / `rpm` that it starts would act on a dangerous one is not tested. Plain `sudo` or `su -` passes on almost nothing and is the safer choice.
* **Variables that bash itself acts on (M6-1)**: with `sudo -E` or plain `su`, on RHEL-family systems, `HISTFILE` and `HISTFILESIZE` could make root's bash empty or shorten any file, for example `/etc/shadow`, just by opening the menu. The allow-list (R-1a) had introduced this. The tool now removes `HISTFILE`, `HISTFILESIZE`, `HISTSIZE`, `HISTCONTROL`, `HISTIGNORE` and `HISTTIMEFORMAT` before anything else, and also `TMOUT` (cancelled menus and cut off the installer's output), `FUNCNEST` and `EXECIGNORE` (stopped the tool halfway), `BASH_COMPAT` and `GLOBSORT` (changed how text and file names are matched or sorted). The Acronis installer does not get these eleven either. So an idle time-out set with `TMOUT` does not close the menu. One case stays, as in earlier versions: under plain `su`, if your shell also exports `SHELLOPTS` with `history`, bash shortens the file before it reads the first line of this tool (see W2). Use `sudo` or `su -`.
* **Commands hidden in `EUID` and `PIPESTATUS` (F1)**: with `sudo -E` or plain `su`, a user could put a command into one of these two variables and root ran it: `EUID` at every start, `PIPESTATUS` when the CVT port checker (`c`) was used. Bash keeps such a value from the environment, and a number comparison evaluates it. Earlier versions have this too. The check for root now asks the system (`id -u`) instead of trusting `EUID`, so a forged value cannot pass it either, and `PIPESTATUS` is removed at the start. The Acronis installer no longer gets `EUID`, `UID` or `PIPESTATUS` from your environment. The rest of the script was searched for the same mistake; nothing else was found.
* **Copied logs, long lines (R-2)**: one long line, such as a large XML file without line breaks, could stall the tool for a minute or more after the installer had ended. A line over 4096 bytes that contains a word like `token`, `password`, `secret` or `api_key`, or `user:password@host`, is now replaced by `[line of N bytes removed: ...]`; the original stays in `/var/log/trueimage-setup.log` if it came from there. Long lines without such a word are still copied byte for byte.
* **snapapi reported as not loaded (R-6)**: on a busy server, *Check components* and *Collect service logs* could now and then say that the `snapapi` kernel module is not loaded although it was. The check no longer depends on timing. The same goes for the DKMS check.
* **CentOS 7**: the installer's small temporary `.log`, `.txt` and `.xml` files (at most 20) are now copied to `~/acronis-installer/` there too. Before, the copy silently did nothing, because its `head` has no `-z`.
* **Certificate errors (R-4)**: if a download fails because the server's certificate is not trusted, the tool now says so and that a private CA belongs in the system's trust store. Before, it only said *Download failed*. With the older `curl` of CentOS 7 and EL 8, a certificate made for another host name was refused without that message; now the tool names this reason too (N11-1).
* **Files root writes into your folder (W1)**: root wrote `audit.log`, the install log, the traffic log, the service-log bundle and the sysinfo report into `~/acronis-installer/` by name. A symlink planted there under such a name made root append to or overwrite any file. Root no longer opens files there itself: every write is done with the rights of the user who owns the folder, or, if the folder belongs to root, only when nobody else can change it. A planted link, FIFO or hard link is replaced by a normal file. What changes for you:
  * These files now belong to you, not to root. An old `audit.log` of root is taken over with its text; one that you cannot read is kept as `audit.log.old`.
  * The install log is written to `/var/log/acronis-install-<host>-<date>-<PID>.log` (readable by root only) and copied to `~/acronis-installer/` as it grows, about every 30 s while the installer runs. If the tool is killed with `kill -9`, only the file in `/var/log` gets the rest.
  * The log of *Backup traffic debug* appears in the folder when you stop the monitor, also with Ctrl-C.
  * If `~/acronis-installer` is a symlink, or a group or others can write to a folder that belongs to root, nothing is written there; the logs in `/var/log` are complete.
* **Clean artifacts, swapped files (N8-1)**: a leftover token file in `~/acronis-installer/` that was replaced by a symlink at the right moment made root overwrite and empty the file behind the link, for example `/etc/shadow`, even with plain `sudo`. The tool now overwrites only the opened file after checking it (regular, one link, owned by root or you) and just removes anything else, with a message. A line break in a file name could also make root delete a file or folder of the same name in the folder you started the tool from; names are now kept whole. Items in the output folder are deleted inside the real folder, so swapping the folder for a link does not help either.
* **`PATH` and shell functions of the user (W2)**: plain `su` keeps the `PATH` and the exported shell functions of your user, so a program or function named like a command (`hostname`, `date`, even `echo`) ran as root. The very first lines of the tool now remove all functions and set a fixed `PATH` for the whole run: `/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin`. This also applies with `sudo`, so a tool that is only in another folder is no longer found. The Acronis installer gets no functions either. If the environment holds a function that bash itself rejects and therefore cannot remove, the tool stops with a message.
  * **What a script cannot prevent with plain `su`**: things that happen before its first line. The file named in `BASH_ENV` runs, `SHELLOPTS=history` with `HISTFILE` and `HISTFILESIZE` shortens a file, and the root shell that `su` opens is itself started with your environment. `USER` and `SUDO_USER` also decide whose `~/acronis-installer/` is used. Use `sudo` or `su -` if you do not fully trust the account you start from.
* **Shell options of the user (L-3)**: under plain `su`, a shell that exports `SHELLOPTS` with `allexport` made the tool pass the registration token on to helpers that run as your user, and `xtrace` printed it. Other options stopped or changed the tool. All options from `SHELLOPTS` and `BASHOPTS` are now set back to bash's defaults at the start, and the Acronis installer no longer gets these two variables.
* **File modes (L-4)**: under plain `su` with a `umask` of `0`, the logs in `/var/log` and `~/acronis-installer/` could be changed by every local user. The tool now takes write access for group and others away, also for the Acronis installer. A stricter `umask` of yours stays (N9-1): with `027` or `077`, the logs, reports and the kept installer are not readable by every local user, and the Acronis installer runs with that `umask` too. If a component of the agent then cannot read its own files, install again with `umask 022`. Logs made earlier keep their mode: `sudo chmod go-w /var/log/acronis-*.log`.
* **Proxy variables (L-2)**: a value such as `http_proxy=pac+file:///...` or `wpad:` made root's `zypper` on Leap 16.0 load and run a proxy script that the user names. Proxy variables now only count if they are `http://`, `https://` or `socks…://` addresses, or just `host:port`. Any other value is dropped with a message, also for the Acronis installer.
* **`TMP_DIR` (N8-2)**: this undocumented variable let your user choose a path at which root made a folder, for example `/etc/nologin`, which blocks logins. A value such as `-delete` made *Clean artifacts* delete the files in your output folder without asking. The variable is now ignored; the copy of a downloaded installer always goes to `~/acronis-installer/`.
* **"Run this file as root?" (N8-3)**: a `y` that was held down before the question and repeated slowly (stalled SSH, busy host) could answer it. You now have to type `yes` and press Enter; anything else means No. That also holds when only the output is piped (`| tee log`), where a repeated `y` and Enter still ran the file at first (N9-2). `cli` mode never asks.
* **Piped answers are refused**: `yes | sudo bash installer-acronis.sh` (or answers from a file, or cron) could confirm an install, *Uninstall* or *Reinstall*, and run a file as root. If the input is not a terminal, *Install*, *Reinstall*, *Uninstall*, *Re-register* and all of `manual` mode now stop at once with a message and exit code 1, and no Yes/No question accepts a Yes, also not "Run this file as root?" and in *Clean artifacts*. That also holds for `manual` mode with an `ACRONIS_BIN` that belongs to root: the tool asks nothing there, but the Acronis wizard would get the piped answers. Ten piped answers that are not in a menu's list also stop the tool; with `yes |` it went on forever. Piping only the output (`| tee log`) still works. To install without questions, use `cli` mode; it is unchanged. *Uninstall*, *Reinstall* and *Re-register* have no unattended form, and the message says so. Programs that make a terminal of their own, such as `script` or `expect`, can still type a Yes.
* **Download authenticity (H4)**: the version list and the file list were fetched again *without* checking the certificate if the first try failed, so someone who controls the network or the proxy could forge them. That second try is gone: a certificate that is not trusted now stops the install with a message, and nothing is downloaded. Everything the tool fetches (lists, installer, acropsh, CVT) must be `https`, also after a redirect.
  * **Redirects of the version and file lists** are followed only to an `https` address on the same host (another port is fine). A redirect to another host or to `http` is refused, and the message shows where it points to. The installer itself may be redirected to any `https` address, because the portal vouches for it. Without `curl` on the machine, no redirect is followed.
  * **Custom portals need `https://`** and a plain address, `https://host[:port]/path`. An `http://` portal is refused, because root would run what it sends. A portal with a self-signed certificate works once its CA is in the system's trust store.
  * Only plain file names from the list are used. A name with a path, another host or special characters is ignored.
  * **What this does not cover:** see *How far a download can be trusted* below.
* **Menu without input (H5)**: started without a terminal (cron, Ansible, a pipe, a closed SSH session, or `sudo` without `-E` that lost `ACRONIS_MODE=cli`), the menu printed itself forever. When the input ends, the tool now stops with a message and exit code 1. *Backup traffic debug* stops too. A question that nobody can answer counts as No, also where Yes is the default, and an install or reinstall is refused before anything is changed.
* **Ctrl-C during an install (H6)**: Ctrl-C, `kill` or a lost SSH session ended the tool, but the Acronis installer went on unseen as root. Now the tool stops it with everything it started, waits until all of it has ended (up to 60 s, then it is killed), saves the logs, and removes the private folder with the token file. The same goes for the uninstaller, `RegisterAgent`, *Collect sysinfo* and downloads.
  * **An interrupted install is not undone.** Packages can be half installed (`dpkg --configure -a` or `rpm -Va` help to check), and an interrupted reinstall can leave the machine without an agent; the tool says so. Run it again to finish. A lost SSH session now always stops the install, cleanly; before, it could also go on unseen or be cut off by the system. Over SSH, start the tool in `tmux` or `screen`, or use `nohup` or `setsid` in `cli` mode, see *Long installs over SSH*.
  * **Lock file:** the Acronis installer does not start while `/tmp/trueimage_inst.lock` exists. If the stopped installer left it behind, the tool removes it, but only when it holds the process number of the installer that this run started and that has ended. If a later install still says that the lock file is found, check that no installer is running (`pgrep -af 'AgentFor.*Linux'` prints nothing), then remove it: `sudo rm /tmp/trueimage_inst.lock`.
  * `kill -9` on the tool cannot be caught: the installer then goes on, as before. A signal during acropsh or the CVT port checker takes effect when that program ends (CVT: at most 5 minutes).
* **Installer checked before use (H7)**: whatever the portal sent was run as root, even a web page, and *Reinstall* removed the working agent before the new installer had shown that it is usable. Now the private copy of every installer (download, local file, `ACRONIS_BIN`, also in `manual` mode) is checked before its first start: not empty, the file format of the Acronis Linux installer, complete according to the sizes it states itself, a Linux program inside with the MD5 that the file states, and made for this CPU. A file that fails is not run and not kept, and on *Reinstall* the current agent stays. *Reinstall* also asks (default No) before it removes the agent if the new installer does not answer a test start.
  * The format was taken from the current agent (26.11, x86_64). If another version is built differently, the tool refuses it, says why and changes nothing. In that case run that `.bin` by hand, and please report it.
* **Esc cancels everywhere (H8)**: in text and password prompts Esc was taken as text. Esc and Enter at the token prompt of *Reinstall* removed the agent and passed a broken token on. Esc now cancels every prompt at once, before anything is changed, also at "Enable installer verbose debug log?", the registration-server and filter prompts, and the SSH password of *Transfer outputs*, where it used to mean "go on without". `q` does the same in menus and Yes/No questions. Both also work when only the output is piped (`| tee log`); there, press Enter after `q`. A registration token with control or non-ASCII characters is refused before anything is changed, also in `cli` mode. In text prompts, arrow keys no longer leave `^[[D` in the text; Backspace, Ctrl-U and Ctrl-W work as before.
  * **Ctrl-D cancels like Esc (N11-2)** in menus and Yes/No questions, and in a text prompt with no text yet. On CentOS 7, a Ctrl-D typed within a few hundredths of a second before a question read its first key counted as Enter, so on *Reinstall* it could remove the agent. Ctrl-Space sends the same code and cancels as well.

**How far a download can be trusted:** the tool proves that the installer came unchanged from the portal, because the certificate is checked, and that it is complete. It does not prove that Acronis made the file. We found no checksum or signature that Acronis publishes for the Linux `.bin`, and a checksum on the portal itself would come from the same server, so the tool does not pretend to check one. Whoever controls the portal, or a CA in your system's trust store, could still deliver a changed installer. The SHA-256 of every downloaded installer is in the install log, so you can compare it between machines or ask Acronis support.

</details>

<details><summary><b>3.4.0</b> — NEW: Collect service logs</summary>

* **NEW menu item `l` Collect service logs** — the agent's service logs of a time range (24 h / 3 days / 7 days / all) in one `service_logs_<host>_<timestamp>.tar.gz`, with an on-screen **Findings** summary: stopped services, snapapi not loaded, portal unreachable, `/var` low on space, clock not synchronized, ERROR/FATAL lines per log.
* Sources: Acronis log folders from KB 60371 (each checked at run time), systemd status + journal of the 4 services, snapapi kernel messages, OS / disk / memory / time / portal context, this tool's logs. `SUMMARY.txt` inside the bundle; 200 MB cap; token file never included.
* **Transfer outputs** now includes these bundles.
* Help: new page *Collect service logs*; *Which feature should I use?* lists it.
* Bash 4.2 (RHEL/CentOS 7) safety: empty arrays in the new Clean artifacts / log collector code no longer trip `set -u`.

</details>

<details><summary><b>3.3.0</b> — NEW: Re-register agent (official Acronis steps)</summary>

* **NEW menu item `g` Re-register agent** — register the installed agent again with a new token (other tenant / portal, offline or deleted machine) **without reinstalling**.
* Follows the official Acronis documentation: `RegisterAgent -o unregister`, then `RegisterAgent -o register -t cloud -a <data center address> --token <token>` ([register](https://www.acronis.com/en/support/documentation/CyberProtectionService/registering-workloads-registration-token-cli.html), [unregister](https://www.acronis.com/en/support/documentation/CyberProtectionService/unregistering-workloads-cli.html), [KB 67492](https://kb.acronis.com/content/67492)).
* Token format checked (`XXXX-XXXX-XXXX`), address must be `https://host`, one Yes/No confirmation, Verification + final verdict; the token never appears in logs or the audit trail.
* Help: new page *Re-register agent*; *Which feature should I use?* moved to key `w`.

</details>

<details><summary><b>3.2.1</b> — FIX: Clean artifacts deleted kept installers without asking</summary>

* **Preview + confirm**: the leftovers are listed with their size and total before anything is deleted; *Delete the leftovers?* defaults to Yes.
* **Installer `.bin` files are asked separately, default No** — before, Clean deleted the installer you chose to keep, so the next Install / Reinstall had to download ~1 GB again (breaking the local-installer reuse of 3.1.0).
* Temp folders (`installer-tmp/`, `cvt_tool/`) are now listed and counted — before they were removed silently, and the result could say "nothing to clean".
* Also cleans `acropsh_x_*/` folders and `acropsh.zip` left by an interrupted acropsh run.
* A **registration-token options-file** left by an interrupted install (SSH drop, kill -9, power loss) is always shredded — before it stayed on disk.
* Final line: `Cleanup completed — N item(s) removed, X freed`, or *Cleanup cancelled — nothing was deleted*; failures are reported (`could not remove …`). Audit log records the counts.

</details>

<details><summary><b>3.2.0</b> — Help rewritten: easy to read and understand</summary>

* **Topic picker** that fits one screen, with the same shortcut letters as the main menu — the old Help was one 62-line wall of text whose top scrolled away.
* **One short page per feature**, always the same layout: *What it does · When to use it · You need · Steps · Result & files · Tips* — in plain words (no "mode-600", "--no-purge" jargon).
* New page **Which feature should I use?** — from a situation ("backup stuck in the portal", "agent broken, keep the registration", …) to the right menu item.
* New pages **Keys & settings** (keys, `ACRONIS_ASCII`, `NO_COLOR`, cli mode) and **Files & contact**.
* Every line fits an 80-column terminal; the picker remembers the last topic.

</details>

<details><summary><b>3.1.3</b> — FIX: Backup traffic debug reported "NO agent-to-cloud connection" during a running backup</summary>

* Root cause: `ss` ran without `-n`, so ports were printed as service names (`:https`) and the `:443` match never hit — the connection count was **always 0**, whatever the agent was doing (bug present since 2.11.0).
* New detection (numeric `ss -tnp`): a connection counts only if it belongs to an Acronis process (`mms`, `aakore`, `acronis*`, `schedul*`, `acro*`) going to an Acronis port (443, 8443, 44445, 55556, 7770–7800), goes to the cloud-storage data ports 44445 / 55556, or goes to the portal IPs. Unrelated HTTPS traffic (kubelet, apt, …) no longer counts.
* The snapshot lists each agent connection (peer + process); every live sample shows `agent conns N`; the log also keeps the full `ss -tnp` output.
* "Stalled" now means upload (TX) below 5 KB/s — a busy NIC is never exactly 0 B/s. Heavy upload with no attributable connection → warning (unknown process name), not an error.

</details>

<details><summary><b>3.1.2</b> — Every feature ends with one clear final result</summary>

Since 3.0.0 several flows just stopped after the spinner's `◇` line, so it was unclear whether the job had finished. Now every feature ends with a **Verification** block where useful and **one final verdict** as the last line:

| Feature | Final verdict |
|---|---|
| Uninstall agent | checks `acronis_mms` stopped + agent files removed → **Uninstall completed** / *traces remain (reboot may be required)* / **Uninstall FAILED** |
| Install agent | checks installer exit code, `acronis_mms`, agent version → **Install completed — agent vX is running** / *finished, but acronis_mms not active* / **Install FAILED** |
| Reinstall agent | same checks → **Reinstall completed — running again (registration kept)** |
| Check components | summary: version, registered agents, feature dirs, snapapi — warns when snapapi is not loaded |
| CVT port checker | one verdict (the 2FA case printed two successes); timeout reported as such |
| acropsh health check | **acropsh completed — health report: path**; only a report created by *this* run counts (an older report was picked up before); warns when no new report was produced |
| Clean artifacts | *nothing to clean* instead of "cleaned (0 file(s))" |
| cli / manual mode | closing `└ Failed. exit N` line on failure too |

</details>

<details><summary><b>3.1.1</b> — FIX: doubled spinner line + Reinstall step counter</summary>

* Spinner line no longer doubles (`Uninstalling agent (--no-purge) 0sDone` followed by a second spinner line). Commands running behind a spinner (uninstaller, sysinfo, scp upload, package install) now have their output captured; on failure the last 10 lines are shown under the `■ failed` line.
* Reinstall step counter is correct from the start (was `7/9` → `8/10`).

</details>

<details><summary><b>3.1.0</b> — Simpler uninstall, new Reinstall agent, local installer reuse</summary>

* **Uninstall agent `(u)`** — one Yes/No confirmation, always a full removal. The second "type UNINSTALL" step and the keep-config question are gone.
* **NEW Reinstall agent `(e)`** — one Yes/No confirmation; prepares the new installer first (local or download, token optional), then removes the agent with `--no-purge` (config, logs & registration kept) and installs again. Cancelling before the removal leaves the current agent untouched.
* **Install agent `(i)`** — new first step *Installer source*: reuse an agent `.bin` already on the machine (`~/acronis-installer/`, current folder, `/tmp`) or download from the portal; with no local file it goes straight to the download. Architecture mismatch → warning + confirmation.
* **cli mode** — `ACRONIS_BIN=/path/file.bin` uses a local installer and skips the download (the file is never deleted afterwards).

</details>

<details><summary><b>3.0.0</b> — UI redesign (Vite / Clack style) + review fixes</summary>

**UI** — every screen now uses one small prompt kit in the style of modern CLI tools: `┌ │ └` guide rail, arrow-key select menus with shortcut letters, y/n toggle confirms, masked token/password input, `◒◐◓◑` spinner ending in a `◇ done` / `■ failed` line, `█░` download bar, Vite-style status block with "ready in N ms". `ACRONIS_ASCII=1` = ASCII symbols, `NO_COLOR` / non-TTY = no colours (clean CI logs in cli mode).

**Fixes found in review**
* Root check now runs before anything is written (non-root users got mkdir / permission errors first).
* cli mode crashed under `set -u` when `ACRONIS_RAIN` or `ACRONIS_TOKEN` was unset (instead of the friendly error).
* `umask 077` for the token file leaked into the whole session — every later log/report became `600` and unreadable over SFTP.
* Registration token was echoed on screen while typing — now masked.
* Menu item `[10]` was unreachable (`read -n1` took `1` = Install).
* Token options-file is now shredded on any exit, including Ctrl-C mid-install.
* acropsh: `TMPDIR` no longer leaks into the session; a manually saved `acropsh.zip` is no longer deleted after each run; ZIP check uses `unzip -tq` (no `file` binary needed); `python3` pre-check.
* Collect SysInfo no longer reports an **old** report as fresh when the systeminfo binary fails.
* Transfer Outputs: default dir `~/acronis-collected` was expanded on the *local* machine; key-auth path now uses `BatchMode=yes` and the same mkdir pre-check; fallback dir is per-user `700` instead of a shared `777`.
* Install result no longer waits up to 30 s after the installer exits.
* WIB clock now really uses `Asia/Jakarta`; "delete installer" removes only the installer just used.

</details>

<details><summary><b>2.13.0</b> — REVERT: Backup Traffic Debug back to NIC-level RX/TX (undo v2.12.0 precision mode)</summary>

v2.12.0 measured Acronis-cloud traffic only via per-socket `ss` counters (bytes_acked). When the agent rotates sockets (e.g. after a backup completes) the old socket's lifetime counters disappear from the sum, which made cumulative totals drift negative — confusing to read. Reverted to the simpler, robust v2.11.0 behavior: whole-NIC RX/TX from `/proc/net/dev` on the default-route interface. Note: NIC-level numbers include all traffic on the interface (SSH sessions, monitoring, other services), not just backup — read the TX flow trend, not absolute values, when correlating with backup progress.

</details>

<details><summary><b>2.11.0</b> — NEW: Backup Traffic Debug ([10]/d) — live RX/TX monitor for stuck backups</summary>

New menu item for diagnosing backups whose progress hangs in the tenant portal. Three phases, all logged to `backup_traffic_<host>_<date>.log` in `~/acronis-installer/`:

1. **Connection snapshot** — `ss -tunp` filtered on Acronis endpoints (ports 443/8443/7793, portal IPs, mms/acronis processes). Zero established connections = the agent cannot reach the cloud at all.
2. **Live rate monitor** — RX/TX on the default-route NIC sampled every 2s from `/proc/net/dev` (no extra packages). Press `q` to stop. During a healthy backup the TX (upload) line flows constantly.
3. **Verdict** — three outcomes: no connection (network/firewall/registration), connection but no traffic for 3+ samples (upload stalled — cloud-side/agent pipeline), or traffic flowing (network healthy; if the portal is still stuck the cause is elsewhere).

Works on any Linux the Acronis agent supports (`/proc`, `ss`, `iproute2`, `read -t` only). Log is picked up by Transfer Outputs [T] and Clean Artifacts [6].

</details>

<details><summary><b>2.10.5</b> — Polish: CVT prompt simplified (drop "NOT this machine's OS login" line and "(e-mail)" hint)</summary>

The v2.10.4 header's second line and the "(e-mail)" hint are removed: the prompt now reads "Enter your Acronis portal credentials (cloudbackup.datacomm.co.id)" followed by "Portal login:". Portal usernames are not always e-mail format, so the hint could mislead.

</details>

<details><summary><b>2.10.4</b> — FIX: CVT credential prompt said only "Login:" — ambiguous (VM login vs portal login)</summary>

The CVT prompt used to show just `Login:` / `Password:`, which users could mistake for the machine's OS credentials. The prompt now states explicitly that the **Acronis portal credentials** are required (cloudbackup.datacomm.co.id), not the local VM login: header line before the input plus "Portal login (e-mail):" label.

</details>

<details><summary><b>2.10.3</b> — FIX: CVT Tool reported "failed (exit 6)" when 2FA was enabled without a cloud certificate</summary>

With 2FA enabled, the Acronis CVT binary only runs its speed-test phase if the machine holds a cloud authentication certificate (issued during the first backup run — KB 47678). Without one, the tool still performs and passes **all port checks**, then prints "No speed test done because agent is not installed and 2FA is enabled" and exits non-zero (observed: 6) — which the installer reported as a scary "CVT failed (exit 6)" even though connectivity was fully verified. The installer now detects that banner in the captured log and reports accurately: all port checks passed, speed test skipped by design, and it will work normally after the first backup. Non-2FA runs are untouched (banner never appears, exit code stays as-is).

</details>

<details><summary><b>2.10.2</b> — FIX: CVT Tool hangs forever when portal user has 2FA enabled</summary>

The CVT (Connection Verification Tool) flow used a one-shot pipe (`printf password | binary`) which closed stdin right after the password line. On 2FA-enabled portal users the binary then asks for the 6-digit OTP code, hits EOF and hangs until the 300s timeout — the code typed by the user never reached the tool. Now a FIFO relay keeps stdin open: the hidden password goes in first, then live keystrokes (the OTP) are relayed to the binary. Works with 2FA on and off; password stays hidden (`read -s`).

</details>

<details><summary><b>2.10.1</b> — README: full menu overview + curl usage (no git clone)</summary>

* Menu Overview now matches the real v2.10 menu: [8] Check Components,
  [9] Collect SysInfo, [T] Transfer Outputs, misc column, footer status
  lines — previously still the old 7-item list.
* Uninstall section documents the **keep-config prompt** (`y` →
  `--no-purge`, reinstall without a new registration token).
* New Usage subsection **“Download with curl (no git clone)”**: `curl -fsSLkO`
  main or pinned tag, then `sudo bash installer-acronis.sh`, plus version
  verification (`grep -m1 'VERSION='`) — no git or clone needed.

</details>

<details><summary><b>2.10.0</b> — NEW: uninstall keep-config option (--no-purge)</summary>

* Uninstall menu now asks **"Keep config, logs & registration for reinstall? [y/N]"** after the second confirmation.
* `y` → uninstaller runs with `--no-purge`: `/opt/acronis` config, logs & registration are kept, so reinstall does not need a new registration token.
* `n` / Enter → previous behaviour (full purge `-a`).
* Audit log records the chosen purge flags.

</details>

<details>
<summary><b>2.9.18</b> — FIX: acropsh service_summary reports now included in Transfer Outputs</summary>

- acropsh writes its HTML report via mkstemp → names like
  `tmpXXXX-service_summary.html`. Transfer Outputs only matched
  `acropsh_*.log/zip`, so reports never shipped. Pattern now includes
  `*-service_summary.html`.
- Legacy reports born in `/tmp` (tool versions ≤ 2.5.3) are copied into
  the output dir first so they ship too.
- CVT output (`cvt_*.log`) was already included — unchanged.

</details>

<details>
<summary><b>2.9.17</b> — NO-DEP+FIX: no sshpass (native SSH_ASKPASS) + destination fallback</summary>

- **Zero new packages**: password auth now uses OpenSSH's built-in
  `SSH_ASKPASS` mechanism — a temp helper script reads the password from
  an env var that exists only inside a subshell. No sshpass, no restarts,
  no downtime, nothing appears in `ps aux` argv.
- `setsid` + `SSH_ASKPASS_REQUIRE=force` make it work both on modern
  OpenSSH and older ones (RHEL 8 era).
- **Permission fix**: before upload, the script ssh-checks the destination
  (`mkdir -p` + `test -w`). If the remote path is not writable for the SSH
  user (e.g. non-root user, restricted home), it automatically falls back
  to `/tmp/acronis-collected` on the destination and tells you.
- Correct exit code + success line even when the fallback path was chosen.

</details>

<details>
<summary><b>2.9.16</b> — FIX+SEC: hidden password prompt for Transfer Outputs</summary>

- 2.9.15 never asked for a password: scp ran detached (`run_bg`), stdin
  disconnected — the SSH password prompt could never appear, transfer hung.
- Now asks **before** the transfer: `read -rs` — input hidden on screen and
  never in shell history.
- Password is passed to scp via the **SSHPASS env var in a subshell**
  (`sshpass -e`): never an argument, so it cannot appear in `ps aux` output.
- Empty input = SSH key auth path (no sshpass involved).
- Auto-installs sshpass (apt/dnf/yum/zypper) if missing.

</details>

<details>
<summary><b>2.9.15</b> — NEW: Transfer Outputs to another host (menu [T], shortcut t)</summary>

- Ships all tool outputs — CVT logs, acropsh logs/zip, Collect SysInfo
  `system_report_*` reports and the audit log — to another host via **SCP** as
  one timestamped tarball (`acronis-outputs_<host>_<ts>.tar.gz`).
- Acronis **installer `.bin` files are never included** (name-pattern gather).
- Interactive prompts: destination host / SSH user (default root) / port (22) /
  remote directory (default `~/acronis-collected`).
- `StrictHostKeyChecking=accept-new` — first connect doesn't hang on the
  yes/no prompt; spinner + elapsed while uploading.
- Tarball contents + size listed before sending; on completion the remote
  path and extract command are printed.

</details>

<details>
<summary><b>2.9.14</b> — FIX: spinner invisible during sysinfo collection</summary>

- 2.9.13 put `>/dev/null 2>&1` **outside** `run_bg` — that redirect silences
  the whole function, spinner included. Output redirect moved inside a
  `bash -c` wrapper: spinner prints to the terminal, the collector binary
  stays quiet. Verified by capturing raw spinner frames on stdout.

</details>

<details>
<summary><b>2.9.13</b> — Collect SysInfo: spinner + live elapsed counter</summary>

- The collection step ran fully silent for potentially minutes — on log-heavy
  machines indistinguishable from a hang. Both paths (systeminfo binary and
  acrocmd fallback) now show the standard tool spinner with a live
  `collecting system report ... Ns` elapsed counter (same `run_bg` used by
  downloads).

</details>

<details>
<summary><b>2.9.12</b> — NEW: Collect System Information (menu [9], shortcut r)</summary>

- Official Acronis KB method for collecting a system report (e.g. for support
  tickets) when the agent is not installed or the machine is offline:
  - **agent ≥ 11.8.177:** runs `/usr/lib/Acronis/BackupAndRecovery/systeminfo`,
    newest report from `/var/lib/Acronis/sysinfo/` is copied to `~/acronis-installer/system_report_<timestamp>/`
  - **older agents:** `acrocmd sysinfo --loc=<path>` fallback
  - neither available → clear guidance on what's missing
- Per KB: collection may take a while; per-log "cannot be collected" errors are
  expected — the utility keeps collecting other logs.

</details>

<details>
<summary><b>2.9.11</b> — CRITICAL: gui/cli install actually runs the installer again</summary>

- **Bug (since 2.9.2):** the 2.9.2 manual-mode refactor accidentally deleted the
  gui/cli launch line — the downloaded `.bin` was **never executed**. The script
  waited on the (already-dead) download pid → fake `Installation completed (exit 0)`
  in seconds and `acronis_mms not active` afterwards.
- **Fix:** restored `"$BIN" $AUTO --options-file=... > >(tee -a "$LOG") 2>&1 &` in
  the gui/cli branch; exit code now comes from the real installer process.
- Manual (tty) mode was unaffected.

</details>

<details>
<summary><b>2.9.10</b> — Check Components fits one screen</summary>

- **Bug:** on short terminals (~26 rows) the Check Components output was taller than the screen — the snapapi kernel-module status and the "Press any key" prompt scrolled out of view, looking like the script died after the section header.
- Feature directories now print as **one line** (`✓Name ✗Name …`), was one line per directory.
- Section separator line dropped.
- Net: ~10 saved rows; full output + prompt fits comfortably on a 26-row terminal.

</details>
<details>
<summary><b>2.9.9</b> — header finished + host info in status block</summary>

- **Updated-date + live clock moved inside the header box** as a third centered line — the old line printed below the box was left-anchored and could overflow past the box's right border. Pure ASCII (no emoji), per the 2.9.8 lesson
- **Header box width now shrink-wraps** to the widest line (fixed 44 cols clipped long lines / left a ragged right side on short ones)
- **New status line: `Host: <hostname> IP: <primary NIC>`** above the Agent status — shows the machine you're operating on at a glance. Primary NIC = the interface owning the default route's source address (via `ip route get`), so multi-NIC servers show the NIC that actually reaches the internet, not a list of all IPs
- Help page header de-emojified (pure ASCII) so its box aligns too

</details>

<details>
<summary><b>2.9.8</b> — header finally symmetric on every terminal</summary>

Root cause of the last ragged edge: the shield emoji inside the header box. Emoji column-width is **font/terminal dependent** — no padding math can be right everywhere. Fix:

- Header box interior is now **pure ASCII** (emoji removed) → box borders align on every terminal/font
- Column width computed locale-independently (ASCII count + non-ASCII runs), not `wc -m` (which counts bytes in C locale, codepoints in UTF-8 — never columns)
- Shield emoji 🛡️ moved to the one-shot intro splash, above the banner

</details>

<details>
<summary><b>2.9.7</b> — symmetric header, status spacing, portal connectivity</summary>

- **Header box centered** — both banner lines now symmetric inside the box (was left-anchored/ragged)
- **Blank line added** between the `Exit` menu item and the agent status block — no more cramped text
- **New portal connectivity line** below the agent status: live TCP probe to `https://cloudbackup.datacomm.co.id` (3s timeout) — shows `Portal: reachable` 🟢 or `unreachable` 🔴 without slowing the menu down

</details>

<details>
<summary><b>2.9.6</b> — intro splash + glitch-free clock</summary>

- **Intro splash**: one-shot "shield arming" animation (growing cyan bar under the banner) when the tool starts — fits the protection theme, gone in under a second
- **Clock fix**: menu no longer clears+redraws every second. It repaints once every **30 seconds** — the 1 Hz full-screen redraw was the source of the terminal glitch/flicker

</details>

<details>
<summary><b>2.9.5</b> — English-only output + aligned menu with descriptions</summary>

- **All user-facing output is now English** (contact-support block translated)
- Menu items **aligned** — every shortcut letter now starts at the same column
- Each menu item gets a **short one-line description** (dim gray, out of the way):

```
[1] Install Agent       (i)  guided multi-portal agent install
[2] Uninstall Agent     (u)  remove agent (two-step confirm)
[3] Check Services      (s)  service status + health verdict
[4] acropsh Tool        (a)  official Acronis health check
[5] CVT Tool            (c)  MSP port checker to portal
[6] Clean Artifacts     (k)  remove leftover tool files
[8] Check Components    (v)  inventory installed components
 ╾───────┤ misc ├───────╼
[7] Help                (h)  usage guide + contacts
[0] Exit               (q)  quit to the shell
```

</details>

<details>
<summary><b>2.9.4</b> — menu polish: updated-date header, live clock, contact info</summary>

- Header shows the tool's **last-updated month/year** + a **live WIB clock** on the main menu (refreshes every second; any keypress stops it instantly)
- **Help** and **Exit** moved into their own separated "misc" column — visually distinct from the operational menu items
- **Help page** now ends with contact information for support:

  ipunk.prasetyo@datacomm.co.id • cloudoperation.engineer@datacomm.co.id

</details>

<details>
<summary><b>2.9.3</b> — cleanup no longer deletes logs/audit trail</summary>

Fix: the post-install cleanup used `rm -rf` on the whole `~/acronis-installer` folder, which also removed the install log `tee` was still writing to (the "No such file or directory" right after "Installer deleted") and wiped `audit.log` on every install. Cleanup now deletes only the `.bin` installer + its `installer-tmp` directory — logs and audit trail stay.

</details>

<details>
<summary><b>2.9.2</b> — manual-mode TUI fix: full-screen wizard</summary>

Fix: in manual mode the .bin was still piped through `tee`, so Acronis' TUI wizard rendered degenerate — a tiny dialog pinned in the top-left corner of a big black terminal. Now manual mode runs the .bin **directly on the controlling terminal** (no pipe), so the wizard fills the screen exactly like a native run: full component checklist, F12 descriptions, Tab/Space navigation.

cli/gui modes unchanged (they still get the tee'd live log + progress messages).

</details>

<details>
<summary><b>2.9.1</b> — third install mode: manual (Acronis' own setup wizard)</summary>

`ACRONIS_MODE=manual` — the guided part (portal picker, version, architecture auto-select, download with progress bar, token in the hidden options-file) stays interactive like GUI mode, but the install step **runs the .bin without `-a`**, so Acronis' own interactive setup wizard appears — the component checklist (Space to tick), F12 component descriptions, Tab navigation. For cases where you want the vendor TUI to drive the install.

Bonus: `ACRONIS_BIN=/path/to/agent.bin` runs an already-downloaded installer wizard directly, skipping the guided flow.

```bash
ACRONIS_MODE=manual sudo -E ./installer-acronis.sh
# or wizard on an existing .bin:
ACRONIS_MODE=manual ACRONIS_BIN=~/acronis-installer/CyberProtect_AgentForLinux_x86_64.bin sudo -E ./installer-acronis.sh
```

</details>

<details>
<summary><b>2.9.0</b> — dual mode: interactive GUI + headless CLI automation</summary>

**CLI mode** — zero prompts, exit codes usable in CI/Ansible/JumpServer automation:

```bash
ACRONIS_MODE=cli ACRONIS_TOKEN=xxx \
  [ACRONIS_PORTAL=1] [ACRONIS_VERSION=latest] [ACRONIS_COMPONENT=] \
  [ACRONIS_DEBUG=1] [ACRONIS_KEEP_BIN=1] \
  sudo -E ./installer-acronis.sh
```

| Env var | Meaning | Default |
|---|---|---|
| `ACRONIS_PORTAL` | `1` = Datacomm preset, or full download-base URL | `1` |
| `ACRONIS_RAIN` | `-C` reg-server override (custom portal only) | .bin built-in |
| `ACRONIS_VERSION` | exact version or `latest` | `latest` |
| `ACRONIS_COMPONENT` | e.g. `AgentForProxmox` | standard agent |
| `ACRONIS_DEBUG` | `1` = installer `-d` verbose | off |
| `ACRONIS_KEEP_BIN` | `1` = keep downloaded .bin | delete |

- Missing token / bad version / bad component / unsupported arch → clean error + `exit 1` (never blocks on a prompt)
- Everything the interactive flow does (multi-portal, arch auto-select, token-in-options-file hidden from `ps`, progress bar) works identically in CLI mode
- GUI menu unchanged — it remains the default when `ACRONIS_MODE` is not set (`gui` = unattended `-a` install; `manual` = Acronis' own wizard, see 2.9.1)

</details>

<details>
<summary><b>2.8.0</b> — multi-portal install</summary>

- **Portal picker** at install start: Datacomm preset, or a **custom portal** where you enter your own download base URL
- **Optional `-C/--rain` registration-server override**: for custom portals you can point registration at any Acronis Cyber Protection service — it is written into the same mode-600 options-file as the token (never visible in `ps`), and shredded after install
- Version scan, architecture auto-select, and the installer download all run against the **chosen portal** instead of the hardcoded Datacomm base
- Portal choice is recorded in the audit log
- Reminder shown when using a non-Datacomm portal: registration tokens do not transfer between portals — get the token from that portal's console

</details>

<details>
<summary><b>2.7.0</b> — loading UX + [8] Check Components</summary>

- **Real progress bars on downloads**: the 1.1 GB installer download now shows a live `% [####----] got/total (elapsed)` bar (polls size against Content-Length) instead of a frozen screen
- **Font-safe spinner**: replaced the braille spinner (which rendered as boxes on PuTTY/Windows terminals) with ASCII `-\|/` plus elapsed seconds
- **Install heartbeat** in human `mm:ss` format
- **New [8] Check Components (v)**: agent version from `installer.version`, registered agents with versions parsed from the Acronis registry XML (e.g. "Agent for Linux (64-bit) 26.7.42848", "Agent for cPanel"), feature directories, and snapapi kernel-module state — a full inventory of what the install actually put on the machine
- HEAD/Content-Length probe now only trusts `200` responses (501 error pages no longer poison the expected size)

</details>

<details>
<summary><b>2.6.0</b> — install hardening: hidden token, components, tmp-dir, debug</summary>

- **Token security**: the registration token is now written to a mode-600 options-file passed via `--options-file` (Acronis' own mechanism to hide sensitive data from `ps`), and the file is shredded after install — the token never appears on the command line or in `ps` output during the long APT phase
- **Component selection**: new step shows the installer's own `--components-list` (e.g. BackupAndRecoveryAgent, AgentForProxmox, MySQLAgentFeature, OracleAgentFeature) — pick a number or press Enter for the standard agent
- **`--tmp-dir`**: installer temp files now go to `~/acronis-installer/installer-tmp/` instead of `/var/tmp`
- **Optional `-d` debug**: prompt before install enables Acronis' verbose log — handy when troubleshooting failed installs

</details>

<details>
<summary><b>2.5.3</b> — acropsh reports born in ~/acronis-installer/</summary>

- `TMPDIR` is now pointed at `~/acronis-installer/` while the health-check runs, so the HTML report is created there natively (no post-run move from `/tmp`); legacy `/tmp` reports are still picked up
- Clean Artifacts info message now reflects reality (cleans both `~/acronis-installer/` and legacy `/tmp`)

</details>

<details>
<summary><b>2.5.2</b> — Help page color fix</summary>

- Fixed the Help page rendering raw `[…m` escape codes: color variables are now defined with ANSI-C quoting (`$'[1m'`) so heredoc output shows real colors instead of literal codes — safe with all existing `echo -e` / `printf %b` call sites

</details>

<details>
<summary><b>2.5.1</b> — all outputs under ~/acronis-installer/</summary>

- Every output now lands in the **real (sudo-invoking) user's** `~/acronis-installer/` directory — visible over SFTP without root: CVT log, acropsh zip + HTML report (moved from `/tmp` and chowned to the user), install log, and the downloaded installer `.bin`
- Audit trail now dual-writes: `~/acronis-installer/audit.log` (user copy) + `/var/log/acronis-tools-<hostname>.log` (root copy)
- Manual acropsh fallback path: `~/acronis-installer/acropsh.zip` (legacy `/tmp/acropsh.zip` still accepted)
- Clean Artifacts cleans both `/tmp` (legacy) and `~/acronis-installer/`

</details>

<details>
<summary><b>2.5.0</b> — Clean Artifacts rename + built-in Help</summary>

- Menu item `Cleanup Tmp` renamed to **Clean Artifacts** (shortcut `k`) — describes the real job: removing leftover artifacts of this tool
- Cleanup now also removes kept `CyberProtect_AgentFor*.bin` installers
- New **Help** menu item (`h`) — in-tool usage guide for every function, log/report locations, and the audit trail

</details>

<details>
<summary><b>2.4.3</b> — installer auto-selected by OS architecture</summary>

- Install flow now **auto-selects the installer** matching the machine's OS and CPU architecture (`uname -m`: x86_64 / x86 / arm64) — no more typing or browsing the 38-file list
- If multiple matches: short numbered pick; if no match (unsupported arch): manual keyword filter fallback (previous behavior)

</details>

<details>
<summary><b>2.4.2</b> — menu footer shows installed agent version</summary>

- Menu footer now displays the **installed Acronis agent version** (e.g. `v26.7.1 build 42848`) alongside the service state — read from `/opt/acronis/var/aakore/installer.version`, with package-manager and `aakore` CLI fallbacks
- Footer states: `running` / `stopped` / `not installed`

</details>

<details>
<summary><b>2.4.1</b> — kmod inactive explainer</summary>

- When `acronis_kmod_service` shows `inactive` in the service table (both in uninstall preview and Check Services), an informational message explains it is a **one-shot DKMS helper** that builds the `snapapi` kernel module then exits — inactive after a successful build is normal; verify the module with `lsmod | grep snapapi`

</details>

<details>
<summary><b>2.4.0</b> — UX overhaul + audit trail + safe uninstall</summary>

- **Audit trail**: every action (start, result, exit code) is appended to `/var/log/acronis-tools-<hostname>.log` — one persistent, reviewable history per host
- **Uninstall is now two-step**: a service summary table is shown **before** anything is removed, then `y/N` confirmation, then typing `UNINSTALL` in full — no accidental removals
- **Pre-uninstall service summary**: colored table of `aakore`, `acronis_mms`, `acronis_schedule`, `acronis_kmod_service` states
- **Numbered step labels** (`Step 1 … Step 6`) guide the install flow
- **Menu footer**: live `acronis_mms` status dot + version shown under the menu
- `Check Services` now renders the same colored table + overall health verdict

</details>

<details>
<summary><b>2.3.1</b> — acropsh report fetchable via SFTP</summary>

- acropsh HTML report (`/tmp/*-service_summary.html`) is now chmod 644 after each run — previously created root-only (600) by Python tempfile, so SFTP users without root could not read it
- The report path is printed after the run for easy retrieval

</details>

<details>
<summary><b>2.3.0</b> — acropsh 401 fixed</summary>

- acropsh download no longer fails with HTTP 401: two-step SharePoint fetch (visit the share page to get the session cookie, then download with it)
- Manual `/tmp/acropsh.zip` fallback still available as plan B

</details>

<details>
<summary><b>2.2.1</b> — CVT password really hidden</summary>

- Root cause found: the packed CVT binary re-enables tty echo on its own password prompt, so `stty -echo` was not enough
- Password is now read hidden by bash itself (`read -rs`) and piped to CVT stdin — nothing is ever echoed to screen or history
- `unset PASSWORD` after use

</details>

<details>
<summary><b>2.2.0</b> — English messages + SemVer</summary>

- All user-facing messages translated to English
- Script header/version now SemVer (`readonly VERSION`)
- CVT: first attempt to hide password via `stty -echo` (superseded by 2.2.1)
- Git tag `v2.2.0`

</details>

<details>
<summary><b>2.1.x / 2.0.x</b> — reliability overhaul</summary>

- Real installer exit code captured via `wait` (spinner could fake “completed”)
- Download validation: exit code + size vs `Content-Length`, real progress bar, atomic move
- Install: live output + 30 s heartbeat; `DEBIAN_FRONTEND=noninteractive` + `NEEDRESTART_MODE=a`
- Uninstall: exit code check + service-stopped verification + path check first
- acropsh: SharePoint 401 detection → manual `/tmp/acropsh.zip` fallback
- Cleanup: narrow, parenthesized `find` patterns — no longer wipes unrelated `/tmp` zips
- `set -e` removed so the menu survives a failed action
- Post-install: verify `acronis_mms` active
- Dead `progress_bar` code removed

</details>

---

## ⚠️ Notes

- **Token & credentials** are entered at runtime — nothing is stored by the script.
- **Vendor scope**: installers are fetched from the Datacomm BaaS portal — this tool is built for that environment.
- If `acronis_mms` stays inactive after install, check `systemctl status acronis_mms` — the kernel module sometimes needs a reboot.

---

<div align="center">

💡 Built and maintained for **dcloud.co.id** — Datacomm Cloud Business infrastructure.

</div>
