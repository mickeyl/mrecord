cask "bildfang" do
  version "1.0.0"
  sha256 "5a3e83512098c35d973c9a0feac8bc091b2c62992c0f3cfb5f83478f334a39f3"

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
