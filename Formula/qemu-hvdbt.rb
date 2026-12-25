class QemuHvdbt < Formula
  desc "Generic machine emulator, with the HybridHypervisor x86 engine"
  homepage "https://www.qemu.org/"
  url "https://download.qemu.org/qemu-11.2.0.tar.xz"
  sha256 "baae6eac4a6dbeffaff194e23f0fe7f72514480071bb2d0f0e9b70c3b4aaded5"
  license "GPL-2.0-only"
  revision 1

  livecheck do
    url "https://www.qemu.org/download/"
    regex(/href=.*?qemu[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  # The engine runs x86 guest code through Hypervisor.framework on Apple silicon
  depends_on arch: :arm64
  depends_on "bison" => :build # target/hexagon needs bison 3; macOS has 2.3
  depends_on "libtool" => :build
  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkgconf" => :build
  depends_on "python-setuptools" => :build
  depends_on "python@3.15" => :build # keep aligned with meson
  depends_on "spice-protocol" => :build
  # Secure Boot vars (Microsoft keys enrolled) are generated at install: QEMU
  # ships the secure x86 firmware but only a blank vars template
  depends_on "virt-firmware" => :build
  depends_on xcode: ["16.0", :build] # the engine is a Swift package
  depends_on :macos

  depends_on "capstone"
  depends_on "dtc"
  depends_on "glib"
  depends_on "gnutls"
  depends_on "jpeg-turbo"
  depends_on "libpng"
  depends_on "libslirp"
  depends_on "libssh"
  depends_on "libusb"
  depends_on "usbredir"
  depends_on "lzo"
  depends_on "ncurses"
  depends_on "nettle"
  depends_on "pixman"
  depends_on "sdl2"
  depends_on "snappy"
  depends_on "spice-server"
  depends_on "vde"
  depends_on "zstd"

  uses_from_macos "flex" => :build
  uses_from_macos "bzip2"

  conflicts_with "qemu", because: "both install the same binaries"

  # Source/HybridHypervisor from AotianNeo/VirtualIntelMacOnAppleSilicon, with the
  # changes this build needs; see https://git.brad-x.com/brad/HybridHypervisor
  resource "engine" do
    url "https://git.brad-x.com/brad/HybridHypervisor/archive/hvdbt-2026.12.25.2.tar.gz"
    sha256 "11149825833924fb39104318a9c8a311dd9c08724f8154668428cd097d34ecbb"
  end

  # QEMU's configure needs the wheel module to install its own Python package;
  # 0.45.1 is the last release without dependencies
  resource "wheel" do
    url "https://files.pythonhosted.org/packages/0b/2c/87f3254fd8ffd29e4c02732eee68a83a1d3c346ae39bc6822dcbcb697f2b/wheel-0.45.1-py3-none-any.whl", using: :nounzip
    sha256 "708e7481cc80179af0e556bbf0cc00b8444c7321e2700b8d8580231d13017248"
  end

  # QEMU 11.2 dropped the 32-bit x86 firmware, and the blank x86 vars template
  # with it, although its own firmware descriptors still name the template for
  # the 64-bit firmware. This is the one from 11.1.4 (same layout).
  resource "edk2-i386-vars" do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/edk2-i386-vars.fd.bz2", using: :nounzip
    sha256 "83470f393b9a200838b2292a65ca5708a109005d65a6422f3fa23cb21c8179b9"
  end

  # The hand-off interface between TCG and the engine, and the x86 glue that drives it
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0001-util-bitmap-add-bitmap_count_and_clear_atomic.patch"
    sha256 "b02c554c62d63123f6ff8a0d491202a0d36ba9fe2a10b0ea0b840c80a76c92c4"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0002-system-add-helpers-for-an-execution-loop-outside-TCG.patch"
    sha256 "f26d198120717181151ed7ef556304476d5f9e135eee93a05919f3f0637872b1"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0003-accel-tcg-add-a-hand-off-interface-for-an-external-C.patch"
    sha256 "43cb63ecf40241caba44e54d9a696af18ea1520f54cdc28cdc942c9a6447f332"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0004-target-i386-hw-intc-apic-hook-the-x86-hand-off-point.patch"
    sha256 "1e0e8241770c6cc6a157d8c4d2e24f6b316876b29017f14abe9b74ef87ef3676"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0005-meson-add-the-hvdbt_engine-option.patch"
    sha256 "c5412ec91e92be9716a1fbaf8f8f324515f24e51c6e2ff35f10559632ef08494"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0006-target-i386-add-the-hvdbt-hybrid-engine-glue.patch"
    sha256 "23c223ac3436bb478765b8626a9a5bca032bfedf7cfcc1e2ef9541439aefc37f"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0007-target-i386-support-PCID-under-TCG.patch"
    sha256 "1a519f961c49a182e3ffb6e7ad2c28932b2d8b7cc10a8148d3208cfeac99d1f4"
  end

  # lseek(SEEK_DATA) on an HFS/APFS-compressed file can fail with ENXIO, and
  # file-posix then reads it as all holes (pflash firmware comes up as zeros).
  # Upstream fix, as carried by MacPorts' qemu port (QEMU issue #3124).
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/qemu-block-file-posix-compressed.patch"
    sha256 "1c6d050635e0fe21c093b082c6f216db0681e95631b9f1467c39ada6d7fa94a4"
  end

  # Cocoa: scaled dirty-rect redraws smear around a guest-drawn cursor
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/qemu-cocoa-dirty-rect-clip.patch"
    sha256 "5185be0601c310d1bdfe5c0dc28485ad3a04da4732ecf913da5da2016e5069be"
  end

  # Cocoa: events during exit (the AOT cache save) used the freed keyboard state
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/qemu-cocoa-exit-kbd.patch"
    sha256 "13561d731ffa2bc131b632f06eeec563ac61361d0f618853008296ee3d65e31b"
  end

  # From UTM's QEMU: CoreAudio jitter buffer, HDA pacing, USB and EDID fixes,
  # PowerMac DMA and reset fixes, the Screamer sound chip, virtio-ramfb,
  # virtio-gpu queue and snapshot fixes
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/qemu-utm-extras.patch"
    sha256 "da2890ea7970b32f2d61fc5e9d9ae221b36f24cc9a0edad35d93ef562cbe0824"
  end

  # -accel hvf,ipa-granule-size=0x1000 (arm64 guests: Venus blob mappings)
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/qemu-hvf-ipa-granule.patch"
    sha256 "e3f81270d52c1b73d663b4a84b2e42c10c4fca3a396ebfcb337ac8683b833d6b"
  end

  def install
    # Remove wheels unless explicitly permitted. Currently this:
    # * removes `meson` so that brew `meson` is always used
    # * keeps `pycotap` and `qemu_qmp` which are pure-python "none-any" wheels (allowed in homebrew/core)
    rm(Dir["python/wheels/*"] - Dir["python/wheels/{pycotap,qemu_qmp}-*-none-any.whl"])
    resource("wheel").stage buildpath/"python/wheels"

    engine = buildpath/"hvdbt-engine"
    resource("engine").stage engine
    # SwiftPM can't apply its own sandbox inside Homebrew's
    inreplace engine/"build.sh", "swift_flags=(--build-system native",
                                 "swift_flags=(--disable-sandbox --build-system native"
    system engine/"build.sh", "release", "--library-only"

    # Only for QEMU: SwiftPM also reads LIBTOOL, and archives the engine with
    # Apple's libtool options, which GNU libtool rejects
    ENV["LIBTOOL"] = "glibtool"

    args = %W[
      --prefix=#{prefix}
      --cc=#{ENV.cc}
      --host-cc=#{ENV.cc}
      --python=#{formula_opt_bin("python@3.15")}/python3.15
      --disable-bsd-user
      --disable-download
      --disable-guest-agent
      --enable-slirp
      --enable-capstone
      --enable-curses
      --enable-fdt=system
      --enable-libssh
      --enable-spice
      --enable-vde
      --enable-virtfs
      --enable-zstd
      --enable-usb-redir
      --extra-cflags=-DNCURSES_WIDECHAR=1
      --hvdbt-engine=#{engine}
      --disable-gtk
      --enable-cocoa
      --enable-sdl
    ]

    # Sharing Samba directories in QEMU requires the samba.org smbd which is
    # incompatible with the macOS-provided version. This will lead to
    # silent runtime failures, so we set it to a Homebrew path in order to
    # obtain sensible runtime errors. This will also be compatible with
    # Samba installations from external taps.
    args << "--smbd=#{HOMEBREW_PREFIX}/sbin/samba-dot-org-smbd"

    # hw/display/apple-gfx.m: error: 'PGTask_t' is unavailable: obsoleted in macOS 27.0
    args << "--disable-pvg" if MacOS.version >= :golden_gate

    system "./configure", *args
    system "make", "V=1", "install"

    resource("edk2-i386-vars").stage do
      (share/"qemu/edk2-i386-vars.fd").binwrite Utils.safe_popen_read("/usr/bin/bunzip2", "-c", "edk2-i386-vars.fd.bz2")
    end
    # The ARM template's name before 11.2; qemuctl looks for it
    (share/"qemu").install_symlink share/"qemu/edk2-aarch64-vars.fd" => "edk2-arm-vars.fd"

    # edk2-i386-secure-vars.fd for edk2-x86_64-secure-code.fd: the blank
    # template with Secure Boot on and the Red Hat PK plus Microsoft's KEK and
    # db certificates enrolled (as Fedora's OVMF_VARS.secboot.fd), so Windows 11
    # and signed Linux boot with Secure Boot enforced. qemuctl --secure_boot
    # picks the pair from this directory.
    system formula_opt_bin("virt-firmware")/"virt-fw-vars",
           "--input", share/"qemu/edk2-i386-vars.fd", "--enroll-redhat", "--secure-boot",
           "--output", share/"qemu/edk2-i386-secure-vars.fd"
  end

  test do
    # 820KB floppy disk image file of FreeDOS 1.2, used to test QEMU
    resource "homebrew-test-image" do
      url "https://www.ibiblio.org/pub/micro/pc-stuff/freedos/files/distributions/1.2/official/FD12FLOPPY.zip"
      sha256 "81237c7b42dc0ffc8b32a2f5734e3480a3f9a470c50c14a9c4576a2561a35807"
    end

    archs = %w[
      aarch64 alpha arm avr hppa i386 loongarch64 m68k microblaze mips
      mips64 mips64el mipsel or1k ppc ppc64 riscv32 riscv64 rx
      s390x sh4 sh4eb sparc sparc64 tricore x86_64 xtensa xtensaeb
    ]
    archs.each do |guest_arch|
      assert_match version.to_s, shell_output("#{bin}/qemu-system-#{guest_arch} --version")
    end

    resource("homebrew-test-image").stage testpath
    assert_match "file format: raw", shell_output("#{bin}/qemu-img info FLOPPY.img")
    assert_path_exists share/"qemu/edk2-i386-secure-vars.fd"
    assert_path_exists share/"qemu/edk2-arm-vars.fd"

    # The engine needs the hypervisor entitlement on qemu-system-x86_64, and the
    # signature mustn't have been clobbered
    output = shell_output("codesign --verify --verbose #{bin}/qemu-system-x86_64 2>&1")
    assert_match "valid on disk", output
    assert_match "satisfies its Designated Requirement", output
    assert_match "com.apple.security.hypervisor",
                 shell_output("codesign -d --entitlements - #{bin}/qemu-system-x86_64 2>&1")
  end
end
