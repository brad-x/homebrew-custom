class QemuUtmAT10 < Formula
  desc "Emulator for x86 and PowerPC with UTM patchset"
  homepage "https://www.qemu.org/"
  url "https://github.com/utmapp/qemu/releases/download/v10.0.12-utm/qemu-10.0.12-utm.tar.xz"
  sha256 "7c9605290b34152debb842e965a55d2e4fbba4793e536ab677b4027e5dc0ba1a"
  license "GPL-2.0-only"
  revision 1
  head "https://github.com/utmapp/qemu.git", branch: "utm-edition"

  depends_on "libtool" => :build
  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "pkg-config" => :build
  depends_on "spice-protocol" => :build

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
  depends_on "vde"
  depends_on "zstd"
  depends_on "spice-server"

  uses_from_macos "bison" => :build
  uses_from_macos "flex" => :build
  uses_from_macos "bzip2"
  uses_from_macos "zlib"

  on_linux do
    depends_on "attr"
    depends_on "cairo"
    depends_on "elfutils"
    depends_on "gdk-pixbuf"
    depends_on "gtk+3"
    depends_on "libcap-ng"
    depends_on "libepoxy"
    depends_on "libx11"
    depends_on "libxkbcommon"
    depends_on "mesa"
    depends_on "systemd"
  end

  fails_with gcc: "5"

  # patches/qemu-10.0.12-utm.patch from UTM (master 3d4b8d8c, after v5.0.9), applied on top
  # of the release tarball the same way UTM's build does
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-utm/qemu-10.0.12-utm.diff"
    sha256 "b3d9931d6099a034031a81bdd9de09d711b18525d648201f348306516acb6002"
  end

  # UTM's Metal SPICE display needs OpenGL (libepoxy), which this build doesn't use
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-utm/qemu-10.0.12-metal-requires-opengl.diff"
    sha256 "f3e7aadddae5a671bfa47a4d5455bf3af9b60457e5020e4b24d58e272ad33395"
  end

  # lseek(SEEK_DATA) on an HFS/APFS-compressed file can fail with ENXIO, and
  # file-posix then reads it as all holes (pflash firmware comes up as zeros).
  # Upstream fix, as carried by MacPorts' qemu port (QEMU issue #3124).
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-utm/qemu-10.0.12-block-file-posix-compressed.diff"
    sha256 "6052698cca6762d4c77047dfa3e2b56b819a9d91b87ee2f9056b0922c09a00ec"
  end

  # Cocoa: scaled dirty-rect redraws smear around a guest-drawn cursor
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-utm/qemu-10.0.12-cocoa-dirty-rect-clip.diff"
    sha256 "92416f0259ed18cea42b823bb58b5ada7179584442272e595afbe6205619ca6c"
  end

  # Cocoa: -display cocoa,retina=off shows a guest pixel as one point
  patch do
    url "https://github.com/brad-x/homebrew-custom/raw/main/patches/qemu-utm/qemu-10.0.12-cocoa-retina-option.diff"
    sha256 "514680beb2579b2c180a3cd9c06ee38a15574b88a36e0d834cd852ec495aafe2"
  end

  def install
    ENV["LIBTOOL"] = "glibtool"

    args = %W[
      --prefix=#{prefix}
      --cc=#{ENV.cc}
      --host-cc=#{ENV.cc}
      --disable-bsd-user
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
    ]

    # Sharing Samba directories in QEMU requires the samba.org smbd which is
    # incompatible with the macOS-provided version. This will lead to
    # silent runtime failures, so we set it to a Homebrew path in order to
    # obtain sensible runtime errors. This will also be compatible with
    # Samba installations from external taps.
    args << "--smbd=#{HOMEBREW_PREFIX}/sbin/samba-dot-org-smbd"

    args += if OS.mac?
      # libepoxy (pulled in via spice-server) has no EGL on macOS, but UTM's
      # display code assumes EGL whenever OpenGL is enabled
      ["--disable-gtk", "--enable-cocoa", "--enable-sdl", "--disable-opengl"]
    else
      ["--enable-gtk"]
    end

    # hw/display/apple-gfx.m: error: 'PGTask_t' is unavailable: obsoleted in macOS 27.0
    args << "--disable-pvg" if OS.mac? && MacOS.version >= :golden_gate

    system "./configure", *args
    system "make", "V=1", "install"

    # UTM's release tarballs ship the EDK2 NVRAM templates (edk2-*-vars.fd) as
    # qcow2 images, but QEMU's firmware descriptors (share/qemu/firmware/*.json)
    # declare them raw, and tools that copy a template for a new VM (qemuctl,
    # libvirt) need raw: a qcow2 copy is rejected as pflash ("invalid size").
    Dir[share/"qemu/edk2-*-vars.fd"].each do |vars|
      next if File.binread(vars, 4) != "QFI\xFB".b

      system bin/"qemu-img", "convert", "-f", "qcow2", "-O", "raw", vars, "#{vars}.raw"
      mv "#{vars}.raw", vars
    end
  end

  test do
    # 820KB floppy disk image file of FreeDOS 1.2, used to test QEMU
    resource "homebrew-test-image" do
      url "https://www.ibiblio.org/pub/micro/pc-stuff/freedos/files/distributions/1.2/official/FD12FLOPPY.zip"
      sha256 "81237c7b42dc0ffc8b32a2f5734e3480a3f9a470c50c14a9c4576a2561a35807"
    end

    archs = %w[
      aarch64 alpha arm avr hppa i386 loongarch64 m68k microblaze microblazeel mips
      mips64 mips64el mipsel or1k ppc ppc64 riscv32 riscv64 rx
      s390x sh4 sh4eb sparc sparc64 tricore x86_64 xtensa xtensaeb
    ]
    archs.each do |guest_arch|
      assert_match version.to_s, shell_output("#{bin}/qemu-system-#{guest_arch} --version")
    end

    resource("homebrew-test-image").stage testpath
    assert_match "file format: raw", shell_output("#{bin}/qemu-img info FLOPPY.img")
    assert_match "file format: raw", shell_output("#{bin}/qemu-img info #{share}/qemu/edk2-i386-vars.fd")

    # On macOS, verify that we haven't clobbered the signature on the qemu-system-x86_64 binary
    if OS.mac?
      output = shell_output("codesign --verify --verbose #{bin}/qemu-system-x86_64 2>&1")
      assert_match "valid on disk", output
      assert_match "satisfies its Designated Requirement", output
    end
  end
end
