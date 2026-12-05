class VmnetHelper < Formula
  desc "Vmnet.framework networking for VMs without running them as root"
  homepage "https://github.com/nirs/vmnet-helper"
  url "https://github.com/nirs/vmnet-helper/archive/refs/tags/v0.13.0.tar.gz"
  sha256 "69e3818b1fc55e30afd9b8f7429c81a71c13ba40674561225b2ab0694bc44a09"
  license "Apache-2.0"

  depends_on "meson" => :build
  depends_on "ninja" => :build
  depends_on "python@3.14" => :build # building/gen-version
  depends_on :macos

  def install
    inreplace "building/gen-version", "#!/usr/bin/env python3",
                                      "#!#{formula_opt_bin("python@3.14")}/python3.14"
    system "meson", "setup", "build", *std_meson_args
    system "meson", "compile", "-C", "build", "--verbose"
    system "meson", "install", "-C", "build"

    # Signed like upstream's build.sh: with the virtualization entitlement it
    # can use vmnet as a regular user on macOS 26 and later (without it:
    # VMNET_FAILURE)
    system "/usr/bin/codesign", "--force", "--sign", "-",
           "--entitlements", "building/entitlements.plist", bin/"vmnet-helper"
  end

  def caveats
    <<~EOS
      On macOS 26 and later vmnet-helper runs as your user; no sudo rule is needed.

      On macOS 15 and earlier it needs root. qemuctl and vmctl start it with
      sudo -n, so allow it without a password, e.g. in /etc/sudoers.d/vmnet-helper
      (edit with sudo visudo -f /etc/sudoers.d/vmnet-helper):
        %staff ALL = (root) NOPASSWD: #{opt_bin}/vmnet-helper
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/vmnet-helper --version")
    assert_match "com.apple.security.virtualization",
                 shell_output("/usr/bin/codesign -d --entitlements - #{bin}/vmnet-helper 2>&1")
  end
end
