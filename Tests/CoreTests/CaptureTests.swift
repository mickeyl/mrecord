import Core
import ScreenCaptureKit
import Testing

@Test func streamConfigurationSurvivesAutoreleasePool() throws {
    let config = autoreleasepool {
        CaptureConfiguration.video(size: CGSize(width: 1440, height: 960), crop: nil, audio: true)
    }
    // SCStream copies the configuration after the temporary objects have gone away.
    _ = SCStream(filter: SCContentFilter(), configuration: config, delegate: nil)
    let copy = try #require(config.copy() as? SCStreamConfiguration)
    #expect(copy.backgroundColor == CGColor(gray: 0, alpha: 0))
    #expect(copy.capturesAudio)
    #expect(copy.width == 1440)
}
