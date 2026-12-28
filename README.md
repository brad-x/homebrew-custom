# homebrew-custom

A personal [Homebrew](https://brew.sh) tap: VM tooling for macOS (QEMU builds,
vmctl) and a few odds and ends.

## Using the tap

```sh
brew tap brad-x/custom
brew trust brad-x/custom
brew install brad-x/custom/<formula>
brew install --cask brad-x/custom/<cask>
```

Since Homebrew 6.0, third-party taps must be trusted before brew will load
their formulae; until then commands that need them fail. `brew trust
brad-x/custom` trusts the whole tap, including formulae added later. To trust
only what you install instead, trust each formula by its full name, including
any dependencies from this tap (`qemu-hvdbt` needs `spice-server`, for example):

```sh
brew trust --formula brad-x/custom/qemu-hvdbt
```

Undo either with `brew untrust brad-x/custom` or
`brew untrust --formula brad-x/custom/<formula>`. See
[Tap Trust](https://docs.brew.sh/Tap-Trust) in Homebrew's docs.

Use the full `brad-x/custom/` name for formulae that share a name with one in
Homebrew core (`qemu`, `qemu@7`, `dmidecode`, `sshpass`), otherwise brew picks
the core one.

Update with `brew update && brew upgrade`. Remove the tap with
`brew untrust brad-x/custom` and `brew untap brad-x/custom` after uninstalling
its formulae.

## Formulae

### Virtual machines

| Formula | What it is |
| --- | --- |
| `qemuctl` | Retired: use the cask `vmctl-app`, which runs the same VMs |
| `vmnet-helper` | vmnet.framework networking for VMs without running them as root |
| `virt-firmware` | Tools for VM firmware (edk2 varstores, Secure Boot keys) |
| `qemu-hvdbt` | QEMU 11.2 for Apple silicon and Intel, with vmctl's own window and, on Apple silicon, the HybridHypervisor x86 engine (conflicts with `qemu`) |
| `qemu-utm@10` | QEMU 10.0 with UTM's patch set |
| `qemu-utm@7` | QEMU 7.2 with UTM's patch set |
| `qemu`, `qemu@7` | QEMU 11.0 and 7.2 |
| `spice-server` | SPICE remote display server, used by the QEMU builds |
| `nbd` | Network Block Device tools |

### vmctl

The cask `vmctl-app` installs [vmctl](https://git.brad-x.com/brad/vmctl), the
Mac app and command line tool for Virtualization.framework and QEMU VMs. It
brings its own QEMU, and runs on macOS 26 or later, on Apple silicon and Intel:

```sh
brew install --cask brad-x/custom/vmctl-app
```

It runs vmctl's installer, which asks for your password.

The cask replaces the `vmctl` formula. If you had the formula, `brew update`
installs the cask in its place (or shows how, if you haven't trusted this tap).
Then remove the old one; your VMs in `~/.vmctl` stay:

```sh
brew uninstall --formula --force vmctl
```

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
