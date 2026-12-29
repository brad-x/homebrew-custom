cask "vmctl-app" do
  version "0.5.0"
  sha256 "144adc7c1a3c769a9260f5c613775141a5239147fe4f787468ca8d5a79b7d7b4"

  url "https://git.brad-x.com/brad/vmctl/releases/download/v#{version}/vmctl-#{version}.pkg"
  name "vmctl"
  desc "Virtual machines with Virtualization.framework and its own QEMU"
  homepage "https://git.brad-x.com/brad/vmctl"

  livecheck do
    url "https://git.brad-x.com/brad/vmctl/releases.rss"
    regex(%r{/releases/tag/v?(\d+(?:\.\d+)+)}i)
  end

  depends_on macos: :tahoe

  # The app, and the command as /usr/local/bin/vmctl
  pkg "vmctl-#{version}.pkg"

  uninstall quit:    "com.brad-x.vmctl",
            pkgutil: ["com.brad-x.vmctl.app", "com.brad-x.vmctl.command"]

  # The virtual machines, in ~/.vmctl, stay
  zap trash: "~/Library/Preferences/com.brad-x.vmctl.plist"
end
