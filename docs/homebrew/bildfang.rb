cask "bildfang" do
  version "1.0.0"
  sha256 "484abce95618e78c7bc2357c1a863fbb5a25bff7a51fbbe883ba5f6deacd5a00"

  url "https://github.com/mickeyl/mrecord/releases/download/v#{version}/Bildfang-#{version}-macOS.zip"
  name "Bildfang"
  desc "Minimal screen recorder with system audio and a command-line client"
  homepage "https://github.com/mickeyl/mrecord"

  depends_on arch: :arm64
  depends_on macos: :sequoia

  app "Bildfang.app"
  binary "#{appdir}/Bildfang.app/Contents/Helpers/mrecord"

  uninstall quit: "de.vanille-media.Bildfang"

  zap trash: "~/Library/Preferences/de.vanille-media.Bildfang.plist"
end
