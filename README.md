> **Edition note:** This repository contains the v0.5.0 Python Model Launcher edition, licensed under MIT. AiBrainWorX OpenSourceCoder is the newer Rust workstation developed separately. Features and measurements documented here apply to this edition and its stated test configuration.

# AiBrainWorX Model Launcher — Linux

Made by **AiBrainWorX**. **[OpenSourceCoder.com](https://opensourcecoder.com/)** is our website and developer hub for this launcher, model profiles, setup guides, and open-source projects. [AiBrainWorX.com](https://aibrainworx.com/) publishes our AI research, news, and hardware tests.

**v0.5.0-alpha.1 · Native 64-bit Linux & WSL2 source package · MIT original code · Made by AiBrainWorX**

![AiBrainWorX Tactical AI Workstation Web UI — Vibe Code with GPU Thermal Matrix, Universal Engine Monitor, and Live Telemetry](media/aibrainworx-webui-vibe-code.png)

[Watch v0.5.0 Showcase on YouTube](https://youtu.be/sgES33RZDZM) · [Agent Install & Config Guide](INSTALL_FOR_AGENTS.md) · [Full Linux Guide](docs/linux.md) · [Web UI Workstation Guide](docs/web-ui-workstation.md) · [Changelog](CHANGELOG.md) · [Model Licenses](MODEL-LICENSES.md) · [Security](SECURITY.md)

## Watch the v0.5.0 Showcase Video

[![Watch AiBrainWorX Model Launcher v0.5.0 Showcase on YouTube](media/aibrainworx-v0.5.0-video-thumb.png)](https://youtu.be/sgES33RZDZM)

▶ **[Watch the full 4:24 walkthrough on YouTube](https://youtu.be/sgES33RZDZM)** — universal NVIDIA / AMD / Intel GPU telemetry, live model loading, Local + Cloud Response Monitor, Live Benchmark Arena, 8-stream SHA-256 GGUF & Basalt installer, 1-click GitHub repo cloner, vision auto-detect, and early NVIDIA NOCA preview.

---

## What's New in v0.5.0-alpha.1 for Linux

Full release history: **[CHANGELOG.md](CHANGELOG.md)**

- **Fullscreen Dockable Sci-Fi Web UI Workstation (`http://127.0.0.1:8085`):** Zero-dependency loopback control deck with 4 resizable dock zones (`L / M / R / B`), 6 instant presets (`Vibe Code`, `Benchmark`, `Telemetry Ops`, `Model Lab`, `Settings`, `Focus`), per-process `X-Awx-Token` session protection, and same-origin API checks.
- **Universal Native Linux Multi-Vendor GPU Detection:** Automatically detects single-GPU and multi-GPU hardware across **NVIDIA** (`nvidia-smi`), **AMD Radeon / Instinct** (`amd-smi` → `rocm-smi` → native kernel `/sys/class/drm/card*/device/` + `hwmon`), and **Intel Arc / iGPU** (`/sys/class/drm` + `hwmon` `i915`/`xe`).
- **Unified Local + Cloud Telemetry & Active Model Router:** Live Engine Monitor, API Request Monitor, and Response Monitor across **all** local backends (`Basalt`, `llama.cpp`, `Strata`, `Ollama`, `LM Studio`, `Compatible`) plus cloud models without mixing metrics, backed by the loopback `/active/v1/*` router and universal `reasoning_effort` auto-mapping guard.
- **Live Benchmark Arena (Local & Cloud):** 6 deterministic suites (`GSM8K-Mini`, `MMLU-Pro-Mini`, `MATH/AIME-Mini`, `IFEval-Mini`, `Needle-in-a-Haystack` `4K–128K`, and `Throughput & TTFT Stress`) plus optional OpenRouter cloud benchmarks with explicit confirmation and HTTP 429 rate-limit handling.
- **180-Model Library + 44 GitHub Repos + 8-Stream SHA-256 Downloader:** Hardware-aware `Fits My Rig` / `VRAM Only` / `★ BEST FIT` badges, grouped 1-click multi-shard GGUF download bundles, `.part` atomic staging with HTTP Range resume, full SHA-256 verification, and 1-click GitHub repository cloning (`Engines`, `Coding & UI`, `Video & Image`, `Voice & Audio`, `Training & Eval`).
- **Native POSIX Managed Lifecycle & Headless SSH Mode:** Pure-Python POSIX process-group control (`app/model_lifecycle.py` & `app/posix_lifecycle.py`), `zenity` / `kdialog` folder pickers, and `--headless` mode for remote Linux GPU servers over SSH port forwarding.
- **Classic Linux Plugin Workspace Preserved:** Pass `bash Launch.sh --legacy` anytime to open the original `0.1.0` Linux plugin-host workspace (`app/linux_app.py` on `127.0.0.1:8765`), alongside `install-linux-runtimes.py` and `migrate-customizations.py`.

![Telemetry Ops 3-column monitoring wall showing Response Monitor, API Request Monitor, Dual-GPU Thermal Matrix, and Host CPU/RAM/Storage](media/aibrainworx-webui-telemetry-ops.png)

![Live Benchmark Arena showing 6 deterministic suites, unified Local + Cloud leaderboard, and live dual-GPU telemetry](media/aibrainworx-webui-benchmark.png)

![Model Lab showing Quick Load Local Model, Models & Multi-GPU Config, Direct Local Chat, and 180-model Library with Fits My Rig hardware badges](media/aibrainworx-webui-model-lab.png)

![Spacious Model Inspector & Installer modal showing grouped multi-shard GGUF quantizations, BEST FIT & FITS VRAM badges, and SHA-256 hashes](media/aibrainworx-webui-hf-installer.png)

![Model & Repo Library switched to 44 curated GitHub AI repositories with owner logos, star counts, and 1-click GitHub Cloner](media/aibrainworx-webui-github-repos.png)

---

## Quick Start (Ubuntu, Debian, Fedora, Arch, Pop!_OS & WSL2)

Requirements: 64-bit Linux with **Python 3.11+**, SQLite, and a modern browser. Optional GUI folder picker: `zenity` or `kdialog`. No weights or engines are bundled or downloaded automatically.

```bash
git clone https://github.com/AiBrainWorXdotCom/AiBrainWorX-Local-AI-Control-Linux.git
cd AiBrainWorX-Local-AI-Control-Linux
chmod +x Setup.sh Launch.sh

# Optional: interactive setup (workspace, ModelRoots, default backend)
bash Setup.sh --configure

# Start the Fullscreen Dockable Web UI Workstation on http://127.0.0.1:8085
bash Launch.sh
```

### Headless Linux GPU Server / SSH Forwarding

```bash
# On your local machine:
ssh -L 8085:127.0.0.1:8085 user@your-linux-rig

# On the Linux GPU rig:
bash Launch.sh --headless --port 8085
```

### Useful CLI Commands

```bash
# Read-only prerequisite & GPU check
bash Setup.sh --check-prerequisites

# Non-interactive setup for scripting
bash Setup.sh --non-interactive --workspace ~/projects/demo --model-dir ~/models --backend llamacpp

# Managed local model lifecycle & diagnostics
bash Launch.sh --action status
bash Launch.sh --action start
bash Launch.sh --action stop
bash Launch.sh --action diagnose

# Classic Linux plugin-host workspace (port 8765)
bash Launch.sh --legacy

# Run local verification & privacy test suite (downloads nothing)
bash Setup.sh
python3 -B tests/check_public_files.py
```

### Optional Native Runtimes & Customization Migration

- **Optional CUDA 13 / Strata / Harness runtime installer:** `python3 install-linux-runtimes.py` (prints plan first; pass `--install` to install into private runtime cache).
- **Preview-first customization migration:** `python3 migrate-customizations.py` (see [docs/user-plugins.md](docs/user-plugins.md)).
- **Classic Activity & Update visibility docs:** [docs/activity-monitor.md](docs/activity-monitor.md), [docs/update-center.md](docs/update-center.md), [docs/context-and-output.md](docs/context-and-output.md).

---

## Built by AiBrainWorX with Neon, Helium, and Astra

AiBrainWorX directs the product. Development, architecture, testing, media production, and GitHub releases for **v0.5.0-alpha.1** were built collaboratively by **AiBrainWorX** with **Neon**, **Helium**, and **Astra**.

Original MIT code does not relicense model weights, third-party runtimes, brands, or external services. See [LICENSE](LICENSE), [MODEL-LICENSES.md](MODEL-LICENSES.md), and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
