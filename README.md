# tmux

[tmux](https://github.com/tmux/tmux) as a single self-contained binary, built natively for Linux and macOS.

[![CI](https://github.com/unpins/tmux/actions/workflows/tmux.yml/badge.svg)](https://github.com/unpins/tmux/actions)
![Linux](https://img.shields.io/badge/Linux-✓-success?logo=linux&logoColor=white)
![macOS](https://img.shields.io/badge/macOS-✓-success?logo=apple&logoColor=white)

Part of the [unpins](https://unpins.org) catalog; install it with [`unpin`](https://github.com/unpins/unpin): `unpin install tmux`.

## Usage

Run the `tmux` program with [unpin](https://github.com/unpins/unpin):

```bash
unpin tmux
```

To install it onto your PATH:

```bash
unpin install tmux
```

## Man pages

`tmux.1` is embedded in the binary — read it with `unpin man tmux`.

## Build locally

```bash
nix build github:unpins/tmux
./result/bin/tmux
```

Or run directly:

```bash
nix run github:unpins/tmux
```

The first invocation will offer to add the [unpins.cachix.org](https://unpins.cachix.org) substituter so most pulls come pre-built.

## Manual download

The [Releases](https://github.com/unpins/tmux/releases) page has standalone binaries for manual download.

## Build notes

### Embedded resources

- **Terminfo fallback list** — a curated set of terminal definitions (xterm, xterm-256color, tmux, tmux-256color, screen, vt100, linux, alacritty, kitty, ghostty, foot, …) is baked into the linked `ncurses` so tmux's outer-terminal rendering works on hosts without `/usr/share/terminfo` (scratch containers, Alpine without `ncurses-terminfo`, busybox-init, …). Host terminfo still wins when present.

### Platforms

- **Windows excluded.** tmux is built on the Unix terminal model — pseudo-terminals (`forkpty`/`grantpt`/`openpty`), a controlling terminal, job control, and process sessions — on top of `fork()`, AF_UNIX sockets, and POSIX signals. This is an OS gap, not a toolchain one: cosmocc actually declares `fork()` and the full POSIX pty API, but on a Windows *host* there is no pseudo-terminal device or session/job-control model for them to bind to (Windows' native equivalent, ConPTY, is a different abstraction tmux doesn't target). The native Linux and macOS builds already cover every POSIX host, so a Cosmopolitan build would only add Windows — the one platform where tmux's core can't run — and buys nothing.

### Features

- **No systemd integration** (socket activation, a cgroup per pane) on Linux: libsystemd does not link statically, so nixpkgs leaves it off in static builds.
- **Unicode widths on i686 and armv7l** come from the C library rather than utf8proc, which nixpkgs turns off on 32-bit targets ([tmux#4597](https://github.com/tmux/tmux/issues/4597)).
- **utmp records** (sessions showing in `who`/`w`) need the `utempter` helper on your `PATH`; most distributions install it outside `PATH`, so tmux usually records nothing.
