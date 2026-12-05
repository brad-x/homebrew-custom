class VirtFirmware < Formula
  include Language::Python::Virtualenv

  desc "Tools for virtual machine firmware (edk2 varstores, Secure Boot keys)"
  homepage "https://gitlab.com/kraxel/virt-firmware"
  url "https://files.pythonhosted.org/packages/a9/60/483319a70dd87397ac82e8660bdb099cbce6a8e4e846f9c21344f09555af/virt_firmware-26.10.tar.gz"
  sha256 "be0554fb20b9046b8c5b24397e722cf67ce6ccd6cee44bf8689ded462b053908"
  license "GPL-2.0-only"

  depends_on "certifi"
  depends_on "cryptography"
  depends_on "libyaml"
  depends_on "python@3.14"

  # crypt_r (a dependency on Python >= 3.13) is only used by the qemutest
  # cloud-init helper, not by the firmware tools, and doesn't build on macOS;
  # resources are installed without their dependencies, so it is left out.

  resource "charset-normalizer" do
    url "https://files.pythonhosted.org/packages/c2/c3/cae6d3bdefd96a941ffc247c714ac4babc488a69012e11c058f6c17c6c47/charset_normalizer-3.5.3.tar.gz"
    sha256 "a250888753faa289e2997962fbb17c4960cbdb58575533ca6fceee68c224bdff"
  end

  resource "idna" do
    url "https://files.pythonhosted.org/packages/7b/f2/49de8a3ad60ecb57466235a74f9446cf644604ae187b9d8bde736ba95a62/idna-3.21.tar.gz"
    sha256 "13c8b14853c5c336eaab526f3390817e9c8fcd8fa175abdd1a7480a5c94f99cb"
  end

  resource "pefile" do
    url "https://files.pythonhosted.org/packages/03/4f/2750f7f6f025a1507cd3b7218691671eecfd0bbebebe8b39aa0fe1d360b8/pefile-2024.8.26.tar.gz"
    sha256 "3ff6c5d8b43e8c37bb6e6dd5085658d658a7a0bdcd20b6a07b1fcfc1c4e9d632"
  end

  resource "pyyaml" do
    url "https://files.pythonhosted.org/packages/76/b8/c0b780928e2fb1c87e9e375818c6f121da2398b071012d1747be300b83f4/pyyaml-6.0.4.tar.gz"
    sha256 "e24bf71af8a432d7808fabff134d38dfe16d3cbb41f2873bb4b1e42422de0a1a"
  end

  resource "requests" do
    url "https://files.pythonhosted.org/packages/ac/c3/e2a2b89f2d3e2179abd6d00ebd70bff6273f37fb3e0cc209f48b39d00cbf/requests-2.34.2.tar.gz"
    sha256 "f288924cae4e29463698d6d60bc6a4da69c89185ad1e0bcc4104f584e960b9ed"
  end

  resource "urllib3" do
    url "https://files.pythonhosted.org/packages/e3/05/b17359e1cefb4f909b5e40b1b90a496d987258916dbbf88e842c729f510e/urllib3-2.8.0.tar.gz"
    sha256 "63bf2ead4c879426ebf22ef2a781eeb4aa3b4ae798a0435506f8687fd5bb9b63"
  end

  def install
    virtualenv_install_with_resources
  end

  test do
    # Generate Secure Boot keys and enroll them in a (JSON) variable store
    system bin/"virt-fw-vars", "--enroll-generate", "Homebrew test", "--secure-boot",
           "--output-json", testpath/"vars.json"
    vars = (testpath/"vars.json").read
    assert_match "\"PK\"", vars
    assert_match "SecureBootEnable", vars
  end
end
