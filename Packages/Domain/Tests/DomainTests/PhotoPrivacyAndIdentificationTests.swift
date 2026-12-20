import Foundation
import Testing
@testable import Domain

@Suite("@REQ-041 @REQ-052 Privacidad de fotos e identificación")
struct PhotoPrivacyAndIdentificationTests {
    /// Construye un JPEG mínimo válido que incluye un bloque APP1 con metadatos EXIF/GPS simulados.
    private func makeJPEGWithFakeEXIF() -> Data {
        var bytes: [UInt8] = [0xFF, 0xD8] // SOI

        // APP1 (EXIF + GPS simulado)
        let fakeExif = Array("Exif\0\0GPS:40.41678,-3.70379;iPhone17Pro".utf8)
        let app1Length = UInt16(fakeExif.count + 2)
        bytes += [0xFF, 0xE1, UInt8(app1Length >> 8), UInt8(app1Length & 0xFF)]
        bytes += fakeExif

        // APP0 (JFIF mínimo)
        bytes += [0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00]

        // SOS + payload + EOI
        bytes += [0xFF, 0xDA, 0x00, 0x04, 0x01, 0x02, 0xAA, 0xBB, 0xFF, 0xD9]
        return Data(bytes)
    }

    @Test("Elimina metadatos EXIF/GPS/modelo antes de enviar la foto")
    func stripsExifAndGpsFromJPEG() throws {
        let raw = makeJPEGWithFakeEXIF()
        let stripper = JPEGMetadataStripper()
        let sanitized = try stripper.stripMetadata(from: raw)

        let text = String(decoding: sanitized.data, as: UTF8.self)
        #expect(!text.contains("GPS:"))
        #expect(!text.contains("iPhone17Pro"))
        #expect(sanitized.data.starts(with: [0xFF, 0xD8]))
        #expect(sanitized.data.suffix(2) == Data([0xFF, 0xD9]))
    }

    @Test("Rechaza fotos vacías o con formato no válido")
    func rejectsInvalidPhotos() {
        let stripper = JPEGMetadataStripper()
        #expect(throws: PhotoPrivacyError.emptyPhoto) {
            try stripper.stripMetadata(from: Data())
        }
        #expect(throws: PhotoPrivacyError.unsupportedFormat) {
            try stripper.stripMetadata(from: Data([0x00, 0x01, 0x02, 0x03]))
        }
    }

    @Test("Limita candidatas a 5, ordenadas por confianza, y detecta confianza baja")
    func capsCandidatesAndFlagsLowConfidence() throws {
        let candidates = try (1...12).map { i in
            IdentificationCandidate(
                species: try Species(scientificName: "Species \(i)"),
                confidence: Double(i) / 20.0
            )
        }
        let result = IdentificationResult(candidates: candidates, providerName: "Pl@ntNet")
        #expect(result.candidates.count == 5)
        #expect(result.candidates.first?.species.scientificName == "Species 12")
        #expect(result.candidates.first?.confidencePercent == 60)
        #expect(result.isLowConfidence == false)

        let uncertain = IdentificationResult(
            candidates: [
                IdentificationCandidate(species: try Species(scientificName: "Desconocida"), confidence: 0.18),
            ],
            providerName: "Pl@ntNet"
        )
        #expect(uncertain.isLowConfidence == true)
    }
}
