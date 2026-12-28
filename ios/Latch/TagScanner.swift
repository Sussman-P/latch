import CoreNFC

// Reads latch://t/<token> from a tag
final class TagScanner: NSObject, NFCNDEFReaderSessionDelegate {
    static var available: Bool { NFCNDEFReaderSession.readingAvailable }

    private var session: NFCNDEFReaderSession?
    private var onToken: (@MainActor (String) -> Void)?

    func scan(_ onToken: @escaping @MainActor (String) -> Void) {
        guard Self.available else { return }
        self.onToken = onToken
        session = NFCNDEFReaderSession(delegate: self, queue: .main, invalidateAfterFirstRead: true)
        session?.alertMessage = "Hold your iPhone near the tag."
        session?.begin()
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        guard let url = messages.first?.records.first?.wellKnownTypeURIPayload(),
              url.scheme == "latch", url.host == "t" else { return }
        let token = url.lastPathComponent
        let handler = onToken
        Task { @MainActor in handler?(token) }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        self.session = nil
    }
}
