import Foundation
import Testing
import LinkPreview

private func validator() -> HEADRequestValidator {
    HEADRequestValidator(session: StubURLProtocol.session())
}

@Suite struct HEADRequestValidatorTests {

    @Test func usesTheHEADMethod() async {
        let url = StubURLProtocol.url(status: 200, expectingMethod: "HEAD")

        #expect(await validator().isReachable(url))
    }

    @Test func doesNotUseGET() async {
        let url = StubURLProtocol.url(status: 200, expectingMethod: "GET")

        #expect(await validator().isReachable(url) == false)
    }

    @Test(arguments: [200, 204, 299])
    func acceptsSuccessStatusCodes(status: Int) async {
        #expect(await validator().isReachable(StubURLProtocol.url(status: status)))
    }

    @Test(arguments: [199, 300, 301, 401, 403, 404, 500])
    func rejectsNonSuccessStatusCodes(status: Int) async {
        #expect(await validator().isReachable(StubURLProtocol.url(status: status)) == false)
    }

    @Test func rejectsTransportErrors() async {
        #expect(await validator().isReachable(StubURLProtocol.url(failure: .transportError)) == false)
    }

    @Test func rejectsNonHTTPResponses() async {
        #expect(await validator().isReachable(StubURLProtocol.url(failure: .nonHTTPResponse)) == false)
    }

}
