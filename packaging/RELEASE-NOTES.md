Merged upstream FoggyBytes/StreamLight 8.8.4 (b02972e), preserving default-host startup, cross-platform packaging and optional Steam artwork. Uses the author's menu sounds on all platforms; old fork mute and volume settings migrate. Windows includes the upstream TV service. Update this fork manually from Releases; the upstream self-updater is disabled.

Experimental unofficial StreamLight fork, developed using GPT Codex. Not fully tested or endorsed by the upstream authors. Build success is not a full streaming compatibility test.

Choose `.pkg.tar.zst` for current CachyOS/Arch; `.deb` for Ubuntu 22.04+/Mint 21+; `.AppImage` for a portable Linux build (X11/XWayland). macOS DMGs are separate for Apple Silicon (`arm64`) and Intel (`x86_64`): open and drag StreamLight to Applications. Windows offers an installer and ZIP.

The native Arch CI package requires OpenSSL 4. On systems still using OpenSSL 3, use AppImage or a native build against that system's libraries; do not bypass pacman's dependency checks.

macOS builds are ad-hoc signed and not notarized; Windows packages are unsigned. The Apple Silicon package is cross-compiled on an Intel Mac and has not been run on ARM hardware. See the repository README and BUILDING.md for installation, limitations and source/build instructions. SHA256SUMS covers all attached packages.

The client includes default-host startup and the upstream author's configurable menu sounds. StreamTweak remains a Windows-only host.

Optional Steam library artwork is available in the [steamgriddb folder](https://github.com/rbaszak/StreamLight/tree/main/steamgriddb). It is not required to install or run the client.
