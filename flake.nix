{
  description = "tmux as a single self-contained binary";

  nixConfig = {
    extra-substituters = [ "https://unpins.cachix.org" ];
    extra-trusted-public-keys = [ "unpins.cachix.org-1:DDaShjbZ8VvcqxeTcAU3kV9vxZQBlyb7V/uLBHfTynI=" ];
  };

  inputs.unpins-lib.url = "github:unpins/nix-lib";

  # darwin builds the same pkgsStatic.tmux as linux. configure.ac rejects
  # `--enable-static` there (AC_MSG_ERROR: darwin has no static libc);
  # mkStandaloneFlake's filterEnableStaticOnDarwin drops the flag, and every
  # pkgsStatic dep is .a-only, so the link still can't pick up a `.dylib`.
  #
  # darwin also clears the `propagated-user-env-packages` postInstall: it
  # references nixpkgs' `tmux-terminfo` passthru, which copies entries from
  # ncurses' on-disk terminfo db, and the engine ncurses installs none
  # (`--disable-db-install`). The binary carries the fallback terminfo
  # (tmux/tmux-256color included) inside libtinfo.a, so nothing is lost.
  #
  # libevent is built with sslSupport = false: tmux uses it only for its event
  # loop, so OpenSSL was dead weight in the closure.
  outputs = { self, unpins-lib }:
    unpins-lib.lib.mkStandaloneFlake {
      inherit self;
      name = "tmux";
      smoke = [ "-V" ];
      smokePattern = "^tmux [0-9]+";

      engine = "unpin-llvm";
      multicall = {
        programs = [{ name = "tmux"; }];
      };
      build = pkgs:
        let
          p = pkgs.pkgsStatic;
          # Fallback terminfo is baked centrally for every engine ncurses, linux +
          # darwin (native-overlay/ncurses.nix), so p.ncurses already carries it.
          # libevent with SSL off (see header): drops the OpenSSL closure + its
          # flaky static-musl test suite that tmux never needed.
          base = (p.tmux.override {
            ncurses = p.ncurses;
            libevent = p.libevent.override { sslSupport = false; };
            # nixpkgs' libutempter lists glib as a buildInput, but its source
            # (utempter.c/iface.c) includes nothing from glib and its Makefile
            # sets `LDLIBS =` empty with no pkg-config — glib is pure vestigial
            # cruft. Left in, it drags the entire glib closure (gio, pcre2,
            # libffi, util-linux, sqlite, …) into tmux's *build* graph on every
            # arch — a multi-minute-per-arch build for zero effect on the output.
            # Drop it via the `glib` arg (overrideAttrs on buildInputs is a
            # silent no-op under pkgsStatic splicing); stdenv filters the null,
            # so libutempter.a is byte-identical and the build graph loses a huge
            # subtree.
            libutempter = p.libutempter.override { glib = null; };
          }).overrideAttrs (old: {
            # configure probes the BUILD host's terminfo for tmux-256color and
            # falls back to `screen` in a cross; pin upstream's preferred value.
            configureFlags = (old.configureFlags or [ ]) ++ [ "--with-TERM=tmux-256color" ];
          });
        in
        if p.stdenv.hostPlatform.isDarwin
        then
          base.overrideAttrs (old: {
            # See the patch header: the bundled base64, not libresolv.
            patches = (old.patches or [ ]) ++ [ ./patches/darwin-bundled-base64.patch ];
            # The `tmux-terminfo` propagation (see header).
            postInstall = "";
          })
        else base;
    };
}
