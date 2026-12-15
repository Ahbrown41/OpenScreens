import XCTest
import Foundation
import zlib
import RFBProtocol
@testable import RFBRendering

/// A server declares each rectangle's size; nothing it declares may make the
/// client reserve memory the data does not back.
final class HostileRectangleTests: XCTestCase {

    func testRectanglesOutsideTheFramebufferAreRejectedBeforeDecoding() {
        let framebuffer = Framebuffer(width: 16, height: 8, pixelFormat: .bgra8888)
        let renderer = FramebufferRenderer(framebuffer: framebuffer, pixelFormat: .bgra8888)

        for encoding in [Encoding.zlib, .zrle, .tight] {
            // 65535×65535 would ask the decoders for gigabytes.
            let huge = FramebufferRect(x: 0, y: 0, width: 65535, height: 65535, encoding: encoding)
            let offEdge = FramebufferRect(x: 12, y: 0, width: 8, height: 8, encoding: encoding)
            for rect in [huge, offEdge] {
                let result = renderer.applyBatch([(rect, Data([0, 0, 0, 4, 1, 2, 3, 4]))], snapshot: false)
                XCTAssertEqual(result.issues.count, 1, "\(encoding) \(rect.width)×\(rect.height)")
                XCTAssertTrue(
                    result.issues.first?.contains("outside") == true,
                    "\(encoding): \(result.issues)")
            }
        }
    }

    func testInflaterGrowsPastItsFirstAllocation() throws {
        // A few KB of input that inflates to 2 MB: well past the storage the
        // inflater starts with, so it has to grow to fit.
        let original = Data((0..<(2 * 1024 * 1024)).map { UInt8(truncatingIfNeeded: $0 / 4096) })
        let compressed = try zlibCompress(original)
        XCTAssertLessThan(compressed.count, 64 * 1024)

        let inflater = try RFBZlibStreamInflater()
        let output = try inflater.decompress(compressed, maxOutputSize: original.count)
        XCTAssertEqual(output, original)
    }

    func testInflaterStillEnforcesItsLimit() throws {
        let original = Data(repeating: 7, count: 1024 * 1024)
        let compressed = try zlibCompress(original)

        let inflater = try RFBZlibStreamInflater()
        XCTAssertThrowsError(try inflater.decompress(compressed, maxOutputSize: original.count - 1))
    }

    private func zlibCompress(_ data: Data) throws -> Data {
        var length = compressBound(uLong(data.count))
        var output = Data(count: Int(length))
        let status = output.withUnsafeMutableBytes { out in
            data.withUnsafeBytes { input in
                compress2(
                    out.bindMemory(to: Bytef.self).baseAddress, &length,
                    input.bindMemory(to: Bytef.self).baseAddress, uLong(data.count),
                    Z_BEST_COMPRESSION)
            }
        }
        guard status == Z_OK else { throw CocoaError(.coderInvalidValue) }
        output.count = Int(length)
        return output
    }
}
