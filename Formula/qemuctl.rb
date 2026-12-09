class Qemuctl < Formula
  include Language::Python::Virtualenv

  desc "QEMU VM manager: CLI and TUI"
  homepage "https://git.brad-x.com/brad/qemuctl"
  url "https://git.brad-x.com/brad/qemuctl.git",
      revision: "799f19a63cf025d7f5ae74f47266273e98cac64f"
  version "0.1.20261208"
  revision: 1
  license :cannot_represent

  depends_on "libyaml"
  depends_on :macos
  depends_on "python@3.14"
  depends_on "swtpm" # TPM2_DEVICE
  depends_on "vmnet-helper" # shared/bridged networks without root

  resource "psutil" do
    url "https://files.pythonhosted.org/packages/aa/c6/d1ddf4abb55e93cebc4f2ed8b5d6dbad109ecb8d63748dd2b20ab5e57ebe/psutil-7.2.2.tar.gz"
    sha256 "0746f5f8d406af344fd547f1c8daa5f5c33dbc293bb8d6a16d80b4bb88f59372"
  end

  resource "pyyaml" do
    url "https://files.pythonhosted.org/packages/76/b8/c0b780928e2fb1c87e9e375818c6f121da2398b071012d1747be300b83f4/pyyaml-6.0.4.tar.gz"
    sha256 "e24bf71af8a432d7808fabff134d38dfe16d3cbb41f2873bb4b1e42422de0a1a"
  end

  def install
    venv = virtualenv_create(libexec, "python3.14")
    venv.pip_install resources
    libexec.install "Python/qemuctl.py"
    (bin/"qemuctl").write <<~SH
      #!/bin/sh
      exec "#{libexec}/bin/python" "#{libexec}/qemuctl.py" "$@"
    SH
    doc.install "Python/README.md"
  end

  def caveats
    <<~EOS
      qemuctl runs the QEMU on your PATH: install one of qemu, brad-x/custom/qemu-hvdbt
      (x86 guests through the HybridHypervisor engine on Apple silicon) or
      brad-x/custom/qemu-utm@10.

      A per-user qemuctl from 'make install' (~/.local/bin/qemuctl) takes precedence
      on your PATH and in vmctl. Remove it with 'make uninstall' in qemuctl's Python
      directory to use this one.
    EOS
  end

  test do
    base = testpath/"vms"
    assert_equal "[]", shell_output("#{bin}/qemuctl -b #{base} folders").strip
    assert_match "graphics_drivers", shell_output("#{bin}/qemuctl -b #{base} options --arch x86_64")
  end
end
