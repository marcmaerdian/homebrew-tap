# Homebrew formula for Passgate, template for Formula/passgate.rb in the tap repository
# marcmaerdian/homebrew-tap. The release workflow fills in version and checksums for each tag.
#
# The Mac programs are built from source. The Linux helpers are prebuilt static binaries from
# the GitHub release: building them needs the swift.org toolchain and the Static Linux SDK,
# which a normal Mac does not have.
class Passgate < Formula
  desc "Answer sudo prompts with AutoFill from the Passwords app, also for servers over ssh"
  homepage "https://github.com/marcmaerdian/Passgate"
  url "https://github.com/marcmaerdian/Passgate/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "5732d3e60c84b2091a2bab5ce7ead38f7c6f89311a9d9339147d8f1e7a5a249d"
  license "MIT"

  depends_on xcode: :build
  depends_on macos: :sequoia

  resource "passgate-remote-linux-x86_64" do
    url "https://github.com/marcmaerdian/Passgate/releases/download/v0.1.0/passgate-remote-linux-x86_64"
    sha256 "913e7316417ba3ab28740f41f45e5243547159a67630646b2727a422ab9784c6"
  end

  resource "passgate-remote-linux-aarch64" do
    url "https://github.com/marcmaerdian/Passgate/releases/download/v0.1.0/passgate-remote-linux-aarch64"
    sha256 "e8ca9f094414cfd1d98f9e449b301c06f641e7f98f933d5ea0934c8bb9e3c51f"
  end

  def install
    system "swift", "build", "--disable-sandbox", "-c", "release",
           "--product", "passgate", "--product", "passgate-askpass"
    bin_path = Utils.safe_popen_read("swift", "build", "-c", "release", "--show-bin-path").chomp
    bin.install "#{bin_path}/passgate", "#{bin_path}/passgate-askpass"

    # `passgate remote install` looks here: ../share/passgate next to the binary.
    helpers = share/"passgate"
    sums = []
    %w[x86_64 aarch64].each do |arch|
      name = "passgate-remote-linux-#{arch}"
      resource(name).stage { helpers.install name }
      chmod 0755, helpers/name
      sums << "#{resource(name).checksum.hexdigest}  #{name}"
    end
    (helpers/"SHA256SUMS").write sums.join("\n") + "\n"
  end

  def caveats
    <<~EOS
      To answer sudo on this Mac with Passgate, add to ~/.zshrc:
        export SUDO_ASKPASS="$(brew --prefix)/bin/passgate-askpass"
        alias sudo='sudo -A'

      For sudo on servers over ssh:
        passgate setup --host <host> --dry-run
        passgate setup --host <host>
        launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/de.marcmaerdian.passgate.agent.plist
        passgate remote install <host>

      Before `brew uninstall passgate`, run `passgate remote uninstall <host>` for each server
      and `passgate setup --remove`, see the README.
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/passgate --version")
    assert_path_exists share/"passgate/passgate-remote-linux-x86_64"
  end
end
