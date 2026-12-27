class Vmctl < Formula
  desc "Mac app and CLI for Virtualization.framework and QEMU VMs"
  homepage "https://git.brad-x.com/brad/vmctl"
  url "https://git.brad-x.com/brad/vmctl.git",
      revision: "74db878ac9e8445c609424af1e69e7e10251da09"
  version "0.1.20261227"
  license :cannot_represent

  depends_on xcode: ["16.0", :build]
  depends_on :macos
  depends_on "swtpm" # TPMs of QEMU VMs
  depends_on "vmnet-helper" # networks of all VMs

  def install
    # SwiftPM's caches stay in the build directory. Its own sandbox (manifest
    # compilation) and swiftc's macro plugin sandbox (SwiftUI's @State is a
    # macro in Xcode 27) can't start inside Homebrew's build sandbox.
    ENV["HOME"] = buildpath/".home"
    ENV["CFFIXED_USER_HOME"] = buildpath/".home"
    spm = %W[
      --package-path vmctl-cli -c release --arch #{Hardware::CPU.arch}
      --disable-sandbox --cache-path #{buildpath}/spm-cache
      --config-path #{buildpath}/spm-config --security-path #{buildpath}/spm-security
    ]

    # The CLI is built first: the app embeds it (Copy Files phase), from
    # vmctl-cli/.build/apple/Products/Release, while SwiftPM's own output
    # directory differs between Xcode releases (asked with --show-bin-path).
    system "/usr/bin/swift", "build", *spm
    cli_dir = Utils.safe_popen_read("/usr/bin/swift", "build", *spm, "--show-bin-path").strip
    products = buildpath/"vmctl-cli/.build/apple/Products/Release"
    products.mkpath
    cp "#{cli_dir}/vmctl-cli", products if Pathname(cli_dir) != products

    xcodebuild "-project", "vmctl.xcodeproj", "-scheme", "vmctl", "-configuration", "Release",
               "-derivedDataPath", buildpath/"dd",
               "-clonedSourcePackagesDirPath", buildpath/"spm",
               "-packageCachePath", buildpath/"spm-cache",
               "-IDEPackageSupportDisableManifestSandbox=YES",
               "-IDEPackageSupportDisablePluginExecutionSandbox=YES",
               "ARCHS=#{Hardware::CPU.arch}", "ONLY_ACTIVE_ARCH=NO",
               "OTHER_SWIFT_FLAGS=-disable-sandbox",
               "CODE_SIGN_IDENTITY=-", "CODE_SIGNING_REQUIRED=NO", "build"

    prefix.install buildpath/"dd/Build/Products/Release/vmctl.app"
    bin.install products/"vmctl-cli" => "vmctl"

    # Virtualization.framework needs the com.apple.security.virtualization
    # entitlement; an ad-hoc signature carries it
    entitlements = buildpath/"vmctl/vmctl.entitlements"
    system "/usr/bin/codesign", "--force", "--sign", "-", "--entitlements", entitlements, bin/"vmctl"
    system "/usr/bin/codesign", "--force", "--deep", "--sign", "-", "--entitlements", entitlements,
           prefix/"vmctl.app"
  end

  def caveats
    <<~EOS
      The app is installed in #{opt_prefix}/vmctl.app. To put it in Applications:
        ln -sf #{opt_prefix}/vmctl.app /Applications/vmctl.app

      For QEMU VMs, install one of qemu, brad-x/custom/qemu-hvdbt (x86 guests
      through the HybridHypervisor engine on Apple silicon) or
      brad-x/custom/qemu-utm@10.

      vmctl can run a Docker host (Alpine Linux with dockerd). Create it in the
      app (+ > Docker Host) or with: vmctl create Docker --docker
      It starts when a docker command connects to it and stops after 15 minutes
      without use. Point docker at it with: docker context use vmctl

      The docker command line tools aren't installed with vmctl:
        brew install docker docker-compose docker-buildx docker-credential-helper
      Coming from OrbStack or Docker Desktop? Their ~/.docker/config.json keeps
      logins in the keychain (credsStore: osxkeychain), which needs
      docker-credential-helper.
    EOS
  end

  test do
    ENV["HOME"] = testpath
    assert_match "No VMs found", shell_output("#{bin}/vmctl list")
    assert_match "com.apple.security.virtualization",
                 shell_output("/usr/bin/codesign -d --entitlements - #{bin}/vmctl 2>&1")
    assert_match "com.apple.security.virtualization",
                 shell_output("/usr/bin/codesign -d --entitlements - #{prefix}/vmctl.app 2>&1")
  end
end
