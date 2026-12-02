class QemuHvdbt < Formula
  desc "Generic machine emulator, with the HybridHypervisor x86 engine"
  homepage "https://www.qemu.org/"
  url "https://download.qemu.org/qemu-11.1.4.tar.xz"
  sha256 "2ec793f6eb71425797906837e05f7539df2ba580810d5bcfcbb06f2dc9b07458"
  license "GPL-2.0-only"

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
  depends_on "python@3.14" => :build # keep aligned with meson
  depends_on "spice-protocol" => :build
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

  # Source/HybridHypervisor from nfzerox/VirtualIntelMacOnAppleSilicon, with the
  # changes this build needs; see https://git.brad-x.com/brad/HybridHypervisor
  resource "engine" do
    url "https://git.brad-x.com/brad/HybridHypervisor/archive/hvdbt-2026.12.01.tar.gz"
    sha256 "2bebf269fb68d0fd656974f518975ab1e323ca9069c3ea3355a0f218514a9e99"
  end

  # The hand-off interface between TCG and the engine, and the x86 glue that drives it
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0001-util-bitmap-add-bitmap_count_and_clear_atomic.patch"
    sha256 "bf4da09484a91ecc7753aa7de2a1e037cf7a7dacb346ecdf540c1fce189bfbc5"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0002-system-add-helpers-for-an-execution-loop-outside-TCG.patch"
    sha256 "6b7e4528eda7abbd239fda2617d89bd71e6c5095b6d5f8d82a5d92e54683d668"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0003-accel-tcg-add-a-hand-off-interface-for-an-external-C.patch"
    sha256 "8f3fd1fdf36580f94d746101a6ed683c9296f9bd304e3110962cf36d367ed03b"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0004-target-i386-hw-intc-apic-hook-the-x86-hand-off-point.patch"
    sha256 "85bbf0e4884b081dc872d6854dd80b94bb1aa6f014bddca2ecec331c2f2fb940"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0005-meson-add-the-hvdbt_engine-option.patch"
    sha256 "37763614cff2822437c1d2a4563ca3377091ded58b4a35459b6980f1aeb36ec1"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0006-target-i386-add-the-hvdbt-hybrid-engine-glue.patch"
    sha256 "407397538555cbd1396afd1730c2db12cb5f2f33fac78f2fb0001ca86e9a65b6"
  end

  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-hvdbt/0007-target-i386-support-PCID-under-TCG.patch"
    sha256 "be051951fec01149c96fb60c78347aa9bcfa26790abd3ad76f713010802d8b20"
  end

  def install
    ENV["LIBTOOL"] = "glibtool"

    # Remove wheels unless explicitly permitted. Currently this:
    # * removes `meson` so that brew `meson` is always used
    # * keeps `pycotap` and `qemu_qmp` which are pure-python "none-any" wheels (allowed in homebrew/core)
    rm(Dir["python/wheels/*"] - Dir["python/wheels/{pycotap,qemu_qmp}-*-none-any.whl"])

    engine = buildpath/"hvdbt-engine"
    resource("engine").stage engine
    # SwiftPM can't apply its own sandbox inside Homebrew's
    inreplace engine/"build.sh", "swift_flags=(--build-system native",
                                 "swift_flags=(--disable-sandbox --build-system native"
    system engine/"build.sh", "release", "--library-only"

    args = %W[
      --prefix=#{prefix}
      --cc=#{ENV.cc}
      --host-cc=#{ENV.cc}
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

    # The engine needs the hypervisor entitlement on qemu-system-x86_64, and the
    # signature mustn't have been clobbered
    output = shell_output("codesign --verify --verbose #{bin}/qemu-system-x86_64 2>&1")
    assert_match "valid on disk", output
    assert_match "satisfies its Designated Requirement", output
    assert_match "com.apple.security.hypervisor",
                 shell_output("codesign -d --entitlements - #{bin}/qemu-system-x86_64 2>&1")
  end
end
