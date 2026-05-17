# image-to-path-linux

> Linux/X11 port of the [ImageToPath](https://github.com/lucian-why/ImageToPath) workflow.
> Copy any image to your clipboard — get the file path back, ready to paste into
> Claude Code, Codex CLI, or any tool that only accepts paths.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

[English](#english) · [中文](#中文)

---

## English

### What it does

1. A small daemon watches the X11 clipboard.
2. When an **image** appears in the clipboard, it is saved to
   `~/Pictures/screenshots/` with a timestamped filename.
3. The clipboard contents are **replaced with the saved file path**.
4. Press `Ctrl+V` anywhere — you paste the path, not the image.

This is exactly what the original Windows
[ImageToPath](https://github.com/lucian-why/ImageToPath) does, rebuilt with
plain shell scripts, Python, and `xclip` so it runs on Linux/X11 with no
GUI framework, no dependencies beyond standard system tools.

### Why

AI coding agents (Claude Code, Codex CLI, OpenCode, …) running in a terminal
typically only accept **file paths**, not raw image data. Without this tool the
flow is: screenshot → save to disk → find the file → copy the path → paste it.
With this tool: screenshot → `Ctrl+V`.

### Requirements

- Linux with **X11** session (Wayland is not supported yet)
- Python 3.8+
- `xclip` (clipboard I/O)
- `maim` *(optional, only for the region-capture helper scripts)*
- A desktop environment that lets you bind keyboard shortcuts (GNOME, KDE, Xfce, i3, …)

### Install

```bash
git clone https://github.com/huiguangx/image-to-path-linux.git
cd image-to-path-linux
./install.sh
```

The installer will:

1. `apt install xclip maim` (asks for `sudo`; uses your distro's package manager hint if not Debian/Ubuntu)
2. Copy four scripts to `~/.local/bin/`
3. Drop a systemd user unit at `~/.config/systemd/user/image-to-path.service`
4. `systemctl --user enable --now image-to-path.service`

That's it. The service starts immediately and re-launches at every login.

Verify it's running:

```bash
systemctl --user status image-to-path
journalctl --user -u image-to-path -f   # live log
```

### Use it

There are three ways to trigger the workflow:

**1. From any source (zero config)**
Copy an image with any tool — the GNOME screenshot UI's "copy to clipboard"
button, browser right-click → "copy image", QQ/WeChat screenshot, Flameshot,
Shutter, …  Then paste anywhere — it comes out as a path.

**2. GNOME shortcut for the built-in screenshot UI**
GNOME's default `Print` key may not exist on a laptop without a
PrintScreen key. Bind it to something else, e.g. Windows-style `Super+Shift+S`:

```bash
gsettings set org.gnome.shell.keybindings show-screenshot-ui "['<Super><Shift>s']"
```

**3. Custom region-capture hotkeys (optional, GNOME only)**
Run the bundled helper to bind `PrintScreen` and `Ctrl+PrintScreen` to:

- `PrintScreen` — drag a region → save + path on clipboard
- `Ctrl+PrintScreen` — drag a region → image only, no save (e.g. paste into chat)

```bash
~/.local/bin/image-to-path-bind-keys
```

⚠️ This **disables** GNOME's default screenshot keybindings. Skip if you want
to keep them.

You can also call the helpers directly from a terminal or bind them to any
shortcut your DE supports:

```bash
image-to-path-region        # region → save + path on clipboard
image-to-path-region-clip   # region → image-only on clipboard
```

### Configuration

The daemon reads a couple of environment variables at startup. The simplest
way to change them is to edit the systemd unit:

```bash
systemctl --user edit image-to-path
```

Drop in:

```ini
[Service]
Environment=IMAGE_TO_PATH_DIR=%h/Pictures/screenshots
Environment=IMAGE_TO_PATH_INTERVAL=0.4
```

| Variable                 | Default                          | Meaning                                |
| ------------------------ | -------------------------------- | -------------------------------------- |
| `IMAGE_TO_PATH_DIR`      | `~/Pictures/screenshots`         | Where saved images go                  |
| `IMAGE_TO_PATH_INTERVAL` | `0.4`                            | Clipboard polling interval, seconds    |

After editing: `systemctl --user restart image-to-path`.

### How it works

```
        ┌─────────────────────────────┐
        │   X11 CLIPBOARD             │
        │   (image/png, image/bmp…)   │
        └──────────────┬──────────────┘
                       │ poll every 0.4s
                       ▼
        ┌─────────────────────────────┐
        │   image-to-path-daemon      │
        │                             │
        │   1. xclip -t TARGETS -o    │
        │   2. xclip -t image/... -o  │
        │   3. md5(data) — dedupe     │
        │   4. write file             │
        │   5. xclip text/plain <—    │
        │      "/path/to/file.png"    │
        └─────────────────────────────┘
```

The two helper scripts (`image-to-path-region` and
`image-to-path-region-clip`) shell out to `maim --select` to grab a region
into the clipboard. The `region-clip` variant drops a marker file so the
daemon **skips** that one image (so you keep raw image bytes for pasting into
chat apps).

### File layout

```
~/.local/bin/
├── image-to-path-daemon        Python daemon (~150 lines)
├── image-to-path-region        Bash, region screenshot → save + path
├── image-to-path-region-clip   Bash, region screenshot → image-only
└── image-to-path-bind-keys     Bash, one-shot GNOME keybind setup

~/.config/systemd/user/
└── image-to-path.service       systemd user unit, starts on login
```

### Uninstall

```bash
./uninstall.sh
```

Removes the scripts, unit file, and stops the service. Your saved screenshots
in `~/Pictures/screenshots/` are kept.

### Limitations

- **X11 only.** Wayland uses a different clipboard protocol; `wl-clipboard`
  support is not implemented yet (PRs welcome).
- The daemon **polls** the clipboard every 0.4 s. X11's `XFixes` selection
  notify protocol would be more elegant, but `xclip` doesn't expose it; in
  practice 0.4 s is invisible.
- Plain text on the clipboard is left alone. Files copied from a file manager
  (`text/uri-list`) are also left alone.

### License

MIT — see [LICENSE](LICENSE).

Inspired by [lucian-why/ImageToPath](https://github.com/lucian-why/ImageToPath)
(Windows). All Linux-specific code is original.

---

## 中文

### 这是啥

把 Windows 上的 [ImageToPath](https://github.com/lucian-why/ImageToPath) 工作流搬到 Linux/X11 上。

剪贴板里出现图片 → 自动存到 `~/Pictures/screenshots/` → 剪贴板内容**自动替换成文件路径**。
任意输入框 `Ctrl+V` 出来的就是路径字符串，可以直接喂给 Claude Code / Codex CLI 这种只认路径的 AI 工具。

### 用法

```bash
git clone https://github.com/huiguangx/image-to-path-linux.git
cd image-to-path-linux
./install.sh
```

安装脚本会：装 `xclip` + `maim`（需要 sudo）、拷脚本到 `~/.local/bin/`、注册 systemd 用户服务并开机自启。

装完试一下：随便截个图，按 Ctrl+V，粘出来是路径就成了。

### 三种触发方式

1. **任何来源的图进剪贴板**就行（GNOME 截图工具点"复制"、浏览器右键复制图、QQ/微信截图……）
2. 笔记本没 PrintScreen 键的话，把 GNOME 截图绑到 Win+Shift+S：
   ```bash
   gsettings set org.gnome.shell.keybindings show-screenshot-ui "['<Super><Shift>s']"
   ```
3. （可选）跑 `~/.local/bin/image-to-path-bind-keys` 接管 PrintScreen 做区域截图 —— 注意这会**覆盖** GNOME 默认截图快捷键。

### 卸载

```bash
./uninstall.sh
```

不会删 `~/Pictures/screenshots/` 里的截图。

### 限制

- 目前只支持 **X11**，Wayland 还没做（欢迎 PR）。
- 服务用轮询的方式（每 0.4 秒查一次剪贴板），不是事件驱动的。

### 协议

MIT，灵感来自 Windows 版 [ImageToPath](https://github.com/lucian-why/ImageToPath)，Linux 这边代码是从零写的。
