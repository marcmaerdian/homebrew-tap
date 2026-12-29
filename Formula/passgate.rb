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
  url "https://github.com/marcmaerdian/Passgate/releases/download/v0.1.6/passgate-macos-universal.tar.gz"
  version "0.1.6"
  sha256 "3184be4d6172456fcd7d37312ab14416c865a11f17880dadd9e954e94e550075"
  license "MIT"

  head do
    url "https://github.com/marcmaerdian/Passgate.git", branch: "main"
    depends_on xcode: :build
  end

  depends_on macos: :sequoia

  resource "passgate-remote-linux-x86_64" do
    url "https://github.com/marcmaerdian/Passgate/releases/download/v0.1.6/passgate-remote-linux-x86_64"
    sha256 "1a8e744c1d2901922d546012c705cceb391403c93f5360ca4481a4b3431b508d"
  end

  resource "passgate-remote-linux-aarch64" do
    url "https://github.com/marcmaerdian/Passgate/releases/download/v0.1.6/passgate-remote-linux-aarch64"
    sha256 "e7e4e3d736392e58c76260ea78d49e0c9e49bdd4b67ad0cb6b50374f76d20590"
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

      sudo on a server over ssh:
        passgate add my-server

      Details, and how to remove Passgate: https://github.com/marcmaerdian/Passgate#readme
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/passgate --version") unless build.head?
    assert_path_exists share/"passgate/passgate-remote-linux-x86_64"
  end
end
