import Foundation
import PlatformServices
public final class MediaFetchPolicyHooks {
    public static var shared = MediaFetchPolicyHooks()
    public var toast: (PlatformWindow, String, String?, (() -> Void)?) -> Void = { _, _, _, _ in }
}
