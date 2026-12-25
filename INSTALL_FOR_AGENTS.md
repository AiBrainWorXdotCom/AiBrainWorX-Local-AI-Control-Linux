# Agent Install & Machine-Adaptive Configuration Guide (Linux & WSL2)

**Audience:** AI coding agents (Antigravity, Claude Code, Codex, OpenCode, Cursor, etc.) and developers setting up **AiBrainWorX Model Launcher — Linux (`v0.5.0-alpha.1`)** on **any** 64-bit Linux distribution (Ubuntu, Debian, Pop!_OS, Fedora, Arch, NixOS, SteamOS, etc.), headless GPU server, or WSL2 environment.

> **Golden Rule:** Every Linux rig has a different distro, GPU vendor (NVIDIA CUDA, AMD ROCm/Vulkan, Intel Arc/iGPU, or CPU-only), RAM/swap sizing, mount layout, and desktop/headless setup. **Always probe the host hardware first (Step 1)** and **confirm storage paths, engines, and downloads with the user before installing or pulling large weights (Step 2)**. Never hardcode personal `$HOME` paths or commit `config.local.json`.

---

## Step 1 — Probe the User's Linux Machine First (Read-Only)

Run this read-only probe before choosing storage mounts, GPU engine builds, or model recommendations.

```bash
# 1. Distro, kernel, CPU, RAM & swap
cat /etc/os-release 2>/dev/null | head -n 4
uname -a
lscpu | grep -E 'Model name|CPU\(s\):' | head -n 4
free -h

# 2. Disk free space across all real filesystems (pick a fast NVMe/SSD mount with >= 50 GB free!)
df -h -x tmpfs -x devtmpfs -x squashfs

# 3. Universal GPU detection (NVIDIA CUDA / AMD ROCm / Linux kernel DRM + hwmon)
if command -v nvidia-smi >/dev/null 2>&1; then
  nvidia-smi | head -n 4
  nvidia-smi --query-gpu=index,name,driver_version,memory.total,memory.free --format=csv
fi
command -v amd-smi >/dev/null 2>&1 && amd-smi static --asic --vram
command -v rocm-smi >/dev/null 2>&1 && rocm-smi --showmeminfo vram
lspci | grep -iE 'vga|3d|display' || true
ls -d /sys/class/drm/card[0-9]*/device/vendor 2>/dev/null || true

# 4. Desktop vs headless SSH / WSL2 detection
printf "DISPLAY=%s WAYLAND_DISPLAY=%s WSL=%s\n" "${DISPLAY:-none}" "${WAYLAND_DISPLAY:-none}" "${WSL_DISTRO_NAME:-no}"

# 5. Built-in read-only prerequisite & engine probe
chmod +x Setup.sh Launch.sh
bash Setup.sh --check-prerequisites
```

### How to Interpret Probe Results
| Finding | Action to Take |
|---|---|
| **Root `/` or `$HOME` mount has `< 40 GB` free** | Place `ModelRoots`, `StateRoot`, and compiled/downloaded inference engines on a spacious NVMe/SSD mount (e.g. `/mnt/data/ai-models` or `<DATA_MOUNT>/ai-models`). |
| **Low RAM (`<= 32 GB`) + zero/small swap on multi-GPU or large-MoE rigs** | Warn user before loading large models; recommend an NVMe swapfile (`16–32 GB`) if RAM+VRAM headroom is tight. |
| **Python `< 3.11` or missing `venv` / `sqlite3`** | Install distro Python 3.11+ packages first (see Step 3) before running `Setup.sh --configure`. |
| **NVIDIA driver CUDA version `< 13.5`** | Match prebuilt `llama.cpp` CUDA binaries to the driver's supported CUDA major/minor version (or compile locally with `cmake -DGGML_CUDA=ON`). |
| **Pre-Blackwell NVIDIA GPU (RTX 20/30/40 series)** | Avoid `NVFP4` GGUFs (no native FP4 tensor cores — can stall or run slowly); prefer **`UD-Q4_K_XL`**, **`UD-Q4_K_S`**, **`Q4_K_M`**, or **`Q5_K_M`**. |
| **AMD Radeon / Instinct GPU** | Use **`llama.cpp` ROCm (`-DGGML_HIP=ON`) or Vulkan (`-DGGML_VULKAN=ON`)**, or **Ollama** ROCm. The launcher detects AMD GPUs natively via `amd-smi` → `rocm-smi` → `/sys/class/drm` + `hwmon`. |
| **Intel Arc / iGPU** | Use **`llama.cpp` Vulkan or SYCL**; the launcher reads Intel DRM (`i915`/`xe`) + `hwmon` automatically. |
| **No `DISPLAY` / `WAYLAND_DISPLAY` (Headless SSH Server)** | Always start with `bash Launch.sh --headless --port 8085` and tunnel via `ssh -L 8085:127.0.0.1:8085 <user>@<host>`. |
| **WSL2** | Works natively over loopback `http://127.0.0.1:8085` (open in Windows browser); store large weights on the Linux ext4 filesystem or fast NVMe mount rather than slow `/mnt/c`. |

---

## Step 2 — Confirm Choices With the User Before Installing or Downloading

Never auto-download models, auto-clone GitHub repositories, auto-install runtimes, or auto-arm NOCA. Confirm with the user first:
1. **Storage mounts & paths:** `WorkspaceRoot` (default coding workspace), `ModelRoots` (where `.gguf` / `.basalt` weights live), and `StateRoot` (private SQLite state, memory, benchmark leaderboard, and logs).
2. **Inference backend(s):**
   - **`llama.cpp` (Managed, MIT, port `8080`):** Recommended universal Linux engine across NVIDIA CUDA, AMD ROCm/Vulkan, Intel Vulkan/SYCL, and CPU, with automatic `mmproj*.gguf` vision detection and `--metrics` telemetry.
   - **Basalt (Managed, port `8083`):** `.basalt` engine with `q4_0`/`int8` KV cache, multi-GPU peer mode, and 1M context support.
   - **Strata (Managed, port `8081`):** Installed Strata JSON configurations (optional runtime installer via `install-linux-runtimes.py` — preview plan first, `--install` only when approved).
   - **Ollama (`11434`) / LM Studio (`1234`) / Compatible (`http://127.0.0.1:<port>/v1`):** External loopback OpenAI-compatible servers (`vLLM`, `llama-swap`, `TabbyAPI`, etc.).
3. **Optional integrations:** Embedded **OpenCode Studio** (MIT), **NOCA Computer Agent** (`8010/8011/8012`, always **DISARMED** by default), **MiniMax H3** ComfyUI GPU handoff (`8191`/`8192`), or classic plugin-host mode (`--legacy` on port `8765`).

---

## Step 3 — Install Distro Prerequisites & Configure `config.local.json`

This edition is a **portable native Python 3.11+ source package** — no compilation step and no bundled model weights.

### Distro System Packages (Install Only What Is Missing)
```bash
# Ubuntu / Debian / Pop!_OS:
sudo apt update && sudo apt install -y python3 python3-venv git zenity

# Fedora:
sudo dnf install -y python3 git zenity

# Arch / Manjaro:
sudo pacman -S --needed python git zenity
```
*(Note: `zenity` or `kdialog` is optional and only used for GUI folder pickers on desktop Linux; omit on headless servers.)*

### Run Setup (Read-Only Plan First, Then Configure)
```bash
chmod +x Setup.sh Launch.sh

# 1. Read-only check & local unit test verification (downloads nothing, writes nothing):
bash Setup.sh --check-prerequisites
bash Setup.sh

# 2. Preview planned config paths without writing:
bash Setup.sh --plan \
  --workspace "$HOME/projects" \
  --model-dir "<DATA_MOUNT>/ai-models" \
  --state-root "<DATA_MOUNT>/ai-state/aibrainworx-launcher" \
  --backend llamacpp

# 3. Write private config.local.json (interactive OR non-interactive):
bash Setup.sh --configure
# OR non-interactive for scripted / agent provisioning:
bash Setup.sh --non-interactive \
  --workspace "$HOME/projects" \
  --model-dir "<DATA_MOUNT>/ai-models" \
  --state-root "<DATA_MOUNT>/ai-state/aibrainworx-launcher" \
  --backend llamacpp
```

---

## Step 4 — Install & Wire Your Linux Inference Engine(s)

### Option A — `llama.cpp` (Recommended Universal GGUF Engine, MIT)
1. Either download the matching Linux prebuilt archive from `https://github.com/ggml-org/llama.cpp/releases` or compile locally for the exact GPU detected in Step 1:
   - **NVIDIA CUDA:** `cmake -B build -DGGML_CUDA=ON && cmake --build build --config Release -j --target llama-server`
   - **AMD ROCm:** `cmake -B build -DGGML_HIP=ON && cmake --build build --config Release -j --target llama-server`
   - **Universal Vulkan (AMD / Intel / NVIDIA):** `cmake -B build -DGGML_VULKAN=ON && cmake --build build --config Release -j --target llama-server`
2. Place the binary under `<DATA_MOUNT>/ai-tools/llama.cpp/llama-server` and verify:
   ```bash
   <DATA_MOUNT>/ai-tools/llama.cpp/llama-server --version
   <DATA_MOUNT>/ai-tools/llama.cpp/llama-server --list-devices
   ```
3. Set `LlamaServerExecutable` in `config.local.json` (or inside **Settings** in the Web UI).

### Option B — Basalt / Strata / Ollama / LM Studio / Compatible
- **Basalt:** Set `BasaltExecutable` in `config.local.json` (default API `http://127.0.0.1:8083/v1`).
- **Optional CUDA 13 / Strata / Harness Runtime Installer:** Preview first with `python3 install-linux-runtimes.py` (read-only plan); only pass `--install` after user approval.
- **Ollama:** `http://127.0.0.1:11434/v1` (managed via `ollama` service).
- **LM Studio:** `http://127.0.0.1:1234/v1`.
- **Compatible API (`vLLM`, `llama-swap`, `TabbyAPI`, etc.):** `http://127.0.0.1:<PORT>/v1` (loopback validation requires `http://127.0.0.1:<PORT>/v1` or `http://127.0.0.1:<PORT>`; port `8082` is reserved for the launcher gateway).

---

## Step 5 — Review `config.local.json` (Strictly Gitignored!)

`Setup.sh --configure` / `--non-interactive` writes `config.local.json` in the repo root. Never commit it — `.gitignore` excludes it and `tests/check_public_files.py --staged` blocks personal paths and secrets.

Reference layout (replace all `<PLACEHOLDERS>` with real absolute paths on the target Linux host):

```json
{
  "PythonExecutable": "/usr/bin/python3",
  "StateRoot": "<DATA_MOUNT>/ai-state/aibrainworx-launcher",
  "WorkspaceRoot": "<USER_CODE_WORKSPACE>",
  "GatewayPort": 8082,
  "WebPort": 8085,
  "ModelBackend": "llamacpp",
  "ModelRoots": [
    "<DATA_MOUNT>/ai-models"
  ],
  "LlamaServerExecutable": "<DATA_MOUNT>/ai-tools/llama.cpp/llama-server",
  "BasaltExecutable": ""
}
```

### Multi-GPU Profile Tuning Hints (`llama.cpp` on Linux)
- **Single GPU:** `gpuLayers: 99`, `splitMode: "layer"`, `tensorSplit: ""`.
- **Dual identical GPUs where one drives X11/Wayland display:** `gpuLayers: 99`, `splitMode: "layer"`, `tensorSplit: "61,39"` (keeps compositor VRAM headroom on the display GPU), `kvMode: "q4_0"` (or `"q8_0"` if VRAM headroom > 6 GB).
- **Headless dual identical GPUs (no desktop compositor):** `tensorSplit: "50,50"` or `""` (equal split).
- **Vision projectors (`--mmproj`):** Only enable when the installed `llama.cpp` `mtmd` library supports that model architecture.

---

## Step 6 — Optional Integrations & Headless systemd Service (Opt-In)

1. **OpenCode Studio & Active Model Router (MIT):**
   - Route OpenCode through **`http://127.0.0.1:8085/active/v1`** (provider `aibrainworx-active/current`, `LOCAL`). Switching or starting any model in the top-left panel updates OpenCode automatically, with universal `reasoning_effort` auto-mapping/stripping.
   - **Sync MCP** creates a timestamped backup of `~/.config/opencode/opencode.json` first and preserves **all** existing MCP servers and providers.
2. **NOCA Computer Agent (Opt-In):**
   - Loopback HTTPS ports **`8010/8011/8012`** (never `8000`/`8001`), `sha256:` token auth, **DISARMED by default** with step-by-step approval (`requireApproval=True`).
3. **MiniMax H3 Local Video Handoff:**
   - Loopback ComfyUI ports **`8191`** / **`8192`**. Keep media local; coordinate VRAM with active dual-GPU LLMs.
4. **Optional Headless Linux `systemd --user` Unit (Ask User First):**
   ```ini
   [Unit]
   Description=AiBrainWorX Model Launcher Web UI (Loopback 127.0.0.1:8085)
   After=network-online.target

   [Service]
   Type=simple
   WorkingDirectory=<REPO_DIR>
   ExecStart=/usr/bin/env bash <REPO_DIR>/Launch.sh --headless --port 8085
   Restart=on-failure
   RestartSec=5

   [Install]
   WantedBy=default.target
   ```
   *(Enable only with user confirmation: `systemctl --user daemon-reload && systemctl --user enable --now aibrainworx-launcher`.)*

---

## Step 7 — Launch & End-to-End Verification Checklist

```bash
# Desktop Linux (opens browser on http://127.0.0.1:8085):
bash Launch.sh

# Headless Linux GPU server / SSH forwarding:
bash Launch.sh --headless --port 8085
# From your client machine:
# ssh -L 8085:127.0.0.1:8085 <user>@<linux-rig>

# Managed CLI lifecycle & diagnostics:
bash Launch.sh --action status
bash Launch.sh --action diagnose

# Classic Linux plugin-host workspace (port 8765):
bash Launch.sh --legacy
```

Verify every item before declaring setup complete:
1. **Health check:** `curl -fsS http://127.0.0.1:8085/api/health` responds `200 OK` on loopback only (`127.0.0.1`).
2. **Universal GPU Telemetry:** GPU Thermal Matrix shows the user's real NVIDIA, AMD, or Intel GPU(s) and VRAM.
3. **Model Discovery & Installer (`Model Lab`):**
   - Local `.gguf` / `.basalt` weights in `ModelRoots` populate **Quick Load Local Model**.
   - Hardware-fit filters (`Fits My Rig` / `VRAM Only`) match the detected GPUs while remaining non-restrictive for browsing or pasting custom HF/GitHub URLs.
   - Downloads stage to `.part`, use 8-stream parallel HTTP Range resume, and verify exact byte size + **SHA-256** before atomic rename.
4. **Managed Start / Active Router / Telemetry:**
   - Click **`Load & Start`** (or `bash Launch.sh --action start`) → confirm `Stopped → Starting → Running`.
   - Test `POST http://127.0.0.1:8085/active/v1/chat/completions` and verify live telemetry in **Engine Monitor** and **API Request Monitor** across all backends.
5. **Clean POSIX Stop:** Click **`Stop`** (or `bash Launch.sh --action stop`) and confirm POSIX process-group cleanup frees GPU VRAM.
6. **Before any Git commit (Contributors & Agents):**
   ```bash
   bash Setup.sh
   python3 -B tests/check_public_files.py --staged
   ```

---

## Common Linux & Hardware Pitfalls (Already Solved)

| Symptom | Cause | Fix |
|---|---|---|
| `Permission denied` on `Setup.sh` or `Launch.sh` | Extracted ZIP without execute bits, or CRLF line endings from Windows copy. | Run `chmod +x Setup.sh Launch.sh` and ensure LF (`\n`) endings (`sed -i 's/\r$//' Setup.sh Launch.sh`). |
| AMD or Intel GPU metrics missing | User not in `render`/`video` group or missing `amd-smi`/`rocm-smi`. | Add user to `render` and `video` groups (`sudo usermod -aG render,video "$USER"`), relogin, and verify `/sys/class/drm/card*/device/`. |
| Folder picker button unavailable on Linux desktop | Neither `zenity` nor `kdialog` installed. | Install `zenity` (GNOME/GTK) or `kdialog` (KDE), or type/paste folder paths directly. |
| Model stalls or runs slowly on RTX 20/30/40 | `NVFP4` GGUF used on pre-Blackwell GPU (no native FP4 tensor cores). | Prefer `UD-Q4_K_XL`, `UD-Q4_K_S`, `Q4_K_M`, or `Q5_K_M` GGUFs. |
| `403` / invalid session token after server restart | Browser tab holds previous process's `X-Awx-Token`. | Refresh the browser tab (`F5` / `Ctrl+R`) at `http://127.0.0.1:8085`. |
| Corrupted weights after moving large files across drives/mounts | Unflushed cache or external USB transfer error. | **Always verify full `sha256sum` on the destination file before deleting the source!** |
