# homebrew-custom

A personal [Homebrew](https://brew.sh) tap: VM tooling for macOS (QEMU builds,
qemuctl, vmctl) and a few odds and ends.

## Using the tap

```sh
brew tap brad-x/custom
brew install brad-x/custom/<formula>
```

Or in one step, without tapping first:

```sh
brew install brad-x/custom/vmctl
```

Use the full `brad-x/custom/` name for formulae that share a name with one in
Homebrew core (`qemu`, `qemu@7`, `dmidecode`, `sshpass`), otherwise brew picks
the core one.

Update with `brew update && brew upgrade`. Remove the tap with
`brew untap brad-x/custom` after uninstalling its formulae.

## Formulae

### Virtual machines

| Formula | What it is |
| --- | --- |
| `vmctl` | Mac app and CLI for Virtualization.framework and QEMU VMs |
| `qemuctl` | QEMU VM manager, CLI and TUI (vmctl uses it for QEMU VMs) |
| `vmnet-helper` | vmnet.framework networking for VMs without running them as root |
| `virt-firmware` | Tools for VM firmware (edk2 varstores, Secure Boot keys) |
| `qemu-hvdbt` | QEMU 11.1 with the HybridHypervisor x86 engine: x86 guests on Apple silicon (arm64 only; conflicts with `qemu`) |
| `qemu-utm@10` | QEMU 10.0 with UTM's patch set |
| `qemu-utm@7` | QEMU 7.2 with UTM's patch set |
| `qemu`, `qemu@7` | QEMU 11.0 and 7.2 |
| `spice-server` | SPICE remote display server, used by the QEMU builds |
| `nbd` | Network Block Device tools |

A typical VM setup:

```sh
brew install brad-x/custom/qemu-hvdbt   # or brad-x/custom/qemu-utm@10, or qemu
brew install brad-x/custom/vmctl        # pulls in qemuctl, vmnet-helper, …
ln -sf "$(brew --prefix vmctl)/vmctl.app" /Applications/vmctl.app
```

qemuctl runs whichever QEMU is on your `PATH`, so install one of the QEMU
formulae alongside it.

On macOS 15 and earlier, `vmnet-helper` needs root: qemuctl and vmctl start it
with `sudo -n`, so add a passwordless sudo rule for it (the exact line is in
`brew info brad-x/custom/vmnet-helper`). On macOS 26 and later this isn't needed.

### Other

| Formula | What it is |
| --- | --- |
| `mediakeysink` | Stops headset and keyboard play buttons from launching Apple Music |
| `cerebro` | Elasticsearch web admin tool |
| `dmidecode` | Hardware information (macOS port) |
| `powerline-status` | Status line plugin for vim, bash and others |
| `sshpass` | Non-interactive ssh password auth |

## Notes

- Formulae build from source; the QEMU ones take a while.
- Post-install steps (app symlinks, sudo rules, Login Items) are printed as
  caveats; `brew info <formula>` shows them again.
- Patches applied by the formulae live in [`patches/`](patches/).
