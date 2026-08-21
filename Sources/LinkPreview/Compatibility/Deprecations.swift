import AudioToolbox

@available(*, deprecated, renamed: "LinkPreviewMetadata")
public typealias LinkPreviewModal = LinkPreviewMetadata

extension LinkPreviewMetadata {

    @available(*, deprecated, renamed: "currency")
    public var currentcy: String? { currency }

}

extension LinkPreview {

    @available(*, deprecated, message: "Unrelated to link previews and will be removed in 2.0.")
    public func playSystemAudio(_ id: SystemSoundID) {
        AudioServicesPlaySystemSound(id)
    }

}
