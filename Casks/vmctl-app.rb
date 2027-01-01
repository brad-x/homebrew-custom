cask "vmctl-app" do
  version "0.5.3"
  sha256 "455011c9e4b9c6e8a5cfe46c5173875b3baad1e49d97774f3e83456fa8e426d1"

  url "https://github.com/brad-x/vmctl/releases/download/v#{version}/vmctl-#{version}.pkg"
  name "vmctl"
  desc "Virtual machines with Virtualization.framework and its own QEMU"
  homepage "https://github.com/brad-x/vmctl"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :tahoe

  # The app, and the command as /usr/local/bin/vmctl
  pkg "vmctl-#{version}.pkg"

  uninstall quit:    "com.brad-x.vmctl",
            pkgutil: ["com.brad-x.vmctl.app", "com.brad-x.vmctl.command"]

  # The virtual machines, in ~/.vmctl, stay
  zap trash: "~/Library/Preferences/com.brad-x.vmctl.plist"
end
