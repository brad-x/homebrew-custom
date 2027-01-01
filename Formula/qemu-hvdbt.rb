class QemuHvdbt < Formula
  desc "Generic machine emulator, with the HybridHypervisor x86 engine"
  homepage "https://www.qemu.org/"
  url "https://download.qemu.org/qemu-11.2.0.tar.xz"
  sha256 "baae6eac4a6dbeffaff194e23f0fe7f72514480071bb2d0f0e9b70c3b4aaded5"
  license "GPL-2.0-only"
  revision 12

  livecheck do
    url "https://www.qemu.org/download/"
    regex(/href=.*?qemu[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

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

  # The engine runs x86 guest code through Hypervisor.framework on Apple
  # silicon. Intel Macs have -accel hvf for that.
  # Source/HybridHypervisor from AotianNeo/VirtualIntelMacOnAppleSilicon, with the
  # changes this build needs; see https://github.com/brad-x/HybridHypervisor
  on_arm do
    depends_on xcode: ["16.0", :build] # the engine is a Swift package

    resource "engine" do
      url "https://github.com/brad-x/HybridHypervisor/releases/download/hvdbt-2026.12.31.2/hvdbt-2026.12.31.2.tar.gz"
      sha256 "8bc500d657555cc29451c5b853a32f95589f71851d9bdc4a42e72dfff232a8cd"
    end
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

  # QEMU's edk2-x86_64-secure-code.fd hangs without System Management Mode, which
  # Hypervisor.framework on Intel Macs doesn't have. This is the same firmware
  # built without SMM_REQUIRE, from the edk2 in QEMU's archive: see qemu/firmware
  # in https://github.com/brad-x/vmctl
  resource "edk2-x86_64-secure-nosmm-code" do
    url "https://raw.githubusercontent.com/brad-x/vmctl/3bbcef069649627d7ef429db60ceb3cace2198b1/qemu/firmware/edk2-x86_64-secure-nosmm-code.fd.bz2", using: :nounzip
    sha256 "571484657a9576358404dca2f3f1d801e4deefe7108293413d3a8f06387542c5"
  end

  # Our changes to QEMU, as one patch file: see https://github.com/brad-x/qemu
  patch do
    url "https://github.com/brad-x/qemu/releases/download/v11.2.0-hvdbt.5/qemu-11.2.0-hvdbt.5.patch"
    sha256 "475bed18fe48b8279e0587806b498f66841d35b29513bf8488a15476cff58d13"
  end

  def install
    # Remove wheels unless explicitly permitted. Currently this:
    # * removes `meson` so that brew `meson` is always used
    # * keeps `pycotap` and `qemu_qmp` which are pure-python "none-any" wheels (allowed in homebrew/core)
    rm(Dir["python/wheels/*"] - Dir["python/wheels/{pycotap,qemu_qmp}-*-none-any.whl"])
    resource("wheel").stage buildpath/"python/wheels"

    if Hardware::CPU.arm?
      engine = buildpath/"hvdbt-engine"
      resource("engine").stage engine
      # SwiftPM can't apply its own sandbox inside Homebrew's
      inreplace engine/"build.sh", "swift_flags=(--build-system native",
                                   "swift_flags=(--disable-sandbox --build-system native"
      system engine/"build.sh", "release", "--library-only"
    end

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
      --disable-gtk
      --enable-cocoa
      --enable-sdl
    ]

    args << "--hvdbt-engine=#{engine}" if Hardware::CPU.arm?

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
    # The ARM template's name before 11.2; vmctl looks for it
    (share/"qemu").install_symlink share/"qemu/edk2-aarch64-vars.fd" => "edk2-arm-vars.fd"

    # edk2-i386-secure-vars.fd for edk2-x86_64-secure-code.fd: the blank
    # template with Secure Boot on and the Red Hat PK plus Microsoft's KEK and
    # db certificates enrolled (as Fedora's OVMF_VARS.secboot.fd), so Windows 11
    # and signed Linux boot with Secure Boot enforced. vmctl --secure-boot
    # picks the pair from this directory.
    system formula_opt_bin("virt-firmware")/"virt-fw-vars",
           "--input", share/"qemu/edk2-i386-vars.fd", "--enroll-redhat", "--secure-boot",
           "--output", share/"qemu/edk2-i386-secure-vars.fd"

    # vmctl takes this one on Intel Macs, with the same vars. Without SMM, an
    # administrator in the guest can change the UEFI settings, so the usual one
    # is better wherever it works.
    resource("edk2-x86_64-secure-nosmm-code").stage do
      (share/"qemu/edk2-x86_64-secure-nosmm-code.fd").binwrite(
        Utils.safe_popen_read("/usr/bin/bunzip2", "-c", "edk2-x86_64-secure-nosmm-code.fd.bz2"),
      )
    end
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
    assert_equal 3_653_632, (share/"qemu/edk2-x86_64-secure-nosmm-code.fd").size

    # The engine needs the hypervisor entitlement on qemu-system-x86_64, and the
    # signature mustn't have been clobbered
    output = shell_output("codesign --verify --verbose #{bin}/qemu-system-x86_64 2>&1")
    assert_match "valid on disk", output
    assert_match "satisfies its Designated Requirement", output
    assert_match "com.apple.security.hypervisor",
                 shell_output("codesign -d --entitlements - #{bin}/qemu-system-x86_64 2>&1")
  end
end
