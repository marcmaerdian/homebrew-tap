# Homebrew formula for Passgate, template for Formula/passgate.rb in the tap repository
# marcmaerdian/homebrew-tap. The release workflow fills in version and checksums for each tag.
#
# Everything is prebuilt, so installing needs neither Xcode nor Swift:
# - the Mac programs as universal binaries (arm64 and x86_64, macOS 15 or later),
# - the Linux helpers as static binaries, which `passgate remote install` copies to servers.
# `brew install --HEAD` builds the Mac programs from source instead (needs Xcode with Swift 6.4).
class Passgate < Formula
  desc "Answer sudo prompts with AutoFill from the Passwords app, also over ssh"
  homepage "https://github.com/marcmaerdian/Passgate"
  url "https://github.com/marcmaerdian/Passgate/releases/download/v0.1.3/passgate-macos-universal.tar.gz"
  version "0.1.3"
  sha256 "c75c042163eac521760e759cfb0154982148c07b753bebd743f0c5d5ac92466f"
  license "MIT"

  head do
    url "https://github.com/marcmaerdian/Passgate.git", branch: "main"
    depends_on xcode: :build
  end

  depends_on macos: :sequoia

  resource "passgate-remote-linux-x86_64" do
    url "https://github.com/marcmaerdian/Passgate/releases/download/v0.1.3/passgate-remote-linux-x86_64"
    sha256 "343cb9c34b679614e35d11ac95c8466a1dbe77f1447d8572e15a3f49e308c773"
  end

  resource "passgate-remote-linux-aarch64" do
    url "https://github.com/marcmaerdian/Passgate/releases/download/v0.1.3/passgate-remote-linux-aarch64"
    sha256 "305bb77d5dd095f6e494341dddcf2e4d9f69ae1c4e30dfcf4cf3be8ab6485784"
  end

  def install
    if build.head?
      # One product per call: with several --product flags, swift build only builds the last one.
      %w[passgate passgate-askpass].each do |product|
        system "swift", "build", "--disable-sandbox", "-c", "release", "--product", product
      end
      bin_path = Utils.safe_popen_read("swift", "build", "-c", "release", "--show-bin-path").chomp
      bin.install "#{bin_path}/passgate", "#{bin_path}/passgate-askpass"
    else
      bin.install "passgate", "passgate-askpass"
    end

    # `passgate remote install` looks here: ../share/passgate next to the binary.
    helpers = share/"passgate"
    sums = []
    %w[x86_64 aarch64].each do |arch|
      name = "passgate-remote-linux-#{arch}"
      resource(name).stage { helpers.install name }
      chmod 0755, helpers/name
      checksum = resource(name).checksum.hexdigest
      sums << "#{checksum}  #{name}"
    end
    (helpers/"SHA256SUMS").write sums.join("\n") + "\n"
  end

  def caveats
    <<~EOS
      sudo on this Mac, add to ~/.zshrc:
        export SUDO_ASKPASS="#{HOMEBREW_PREFIX}/bin/passgate-askpass"
        alias sudo='sudo -A'

      sudo on servers over ssh:
        passgate setup --host my-server
        launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/de.marcmaerdian.passgate.agent.plist
        passgate remote install my-server

      Details, and how to remove Passgate: https://github.com/marcmaerdian/Passgate#readme
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/passgate --version") unless build.head?
    assert_path_exists share/"passgate/passgate-remote-linux-x86_64"
  end
end
