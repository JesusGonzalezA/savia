import Foundation

public enum PhotoPrivacyError: Error, Sendable, Equatable {
    case emptyPhoto
    case unsupportedFormat
}

/// Foto ya limpiada de metadatos EXIF/GPS/dispositivo.
/// Solo puede crearse mediante un limpiador de metadatos para garantizar privacidad por tipos.
public struct SanitizedPhoto: Sendable, Equatable {
    public let data: Data

    internal init(sanitizedData: Data) {
        self.data = sanitizedData
    }
}

public protocol PhotoMetadataStripper: Sendable {
    func stripMetadata(from rawPhoto: Data) throws -> SanitizedPhoto
}

/// Elimina segmentos de metadatos JPEG (APP1 EXIF/GPS/XMP, APP2 ICC/FlashPix, APP13 IPTC, COM)
/// en Swift puro para que ninguna foto salga del dispositivo con ubicación, fecha o modelo de iPhone.
public struct JPEGMetadataStripper: PhotoMetadataStripper {
    public init() {}

    public func stripMetadata(from rawPhoto: Data) throws -> SanitizedPhoto {
        let bytes = [UInt8](rawPhoto)
        guard bytes.count >= 4, bytes[0] == 0xFF, bytes[1] == 0xD8 else {
            throw bytes.isEmpty ? PhotoPrivacyError.emptyPhoto : PhotoPrivacyError.unsupportedFormat
        }

        var output: [UInt8] = [0xFF, 0xD8]
        var index = 2

        while index < bytes.count {
            guard bytes[index] == 0xFF else {
                throw PhotoPrivacyError.unsupportedFormat
            }
            while index < bytes.count && bytes[index] == 0xFF {
                index += 1
            }
            guard index < bytes.count else { break }
            let marker = bytes[index]
            index += 1

            // Start of Scan (SOS) o End of Image (EOI): copiamos el resto de los datos de imagen tal cual.
            if marker == 0xDA || marker == 0xD9 {
                output.append(0xFF)
                output.append(marker)
                if index < bytes.count {
                    output.append(contentsOf: bytes[index...])
                }
                break
            }

            // Marcadores sin longitud (RST0..RST7, TEM)
            if (0xD0...0xD7).contains(marker) || marker == 0x01 {
                output.append(0xFF)
                output.append(marker)
                continue
            }

            guard index + 1 < bytes.count else {
                throw PhotoPrivacyError.unsupportedFormat
            }
            let length = Int(bytes[index]) << 8 | Int(bytes[index + 1])
            guard length >= 2, index + length <= bytes.count else {
                throw PhotoPrivacyError.unsupportedFormat
            }

            // Descartamos APP1 (EXIF/GPS/XMP), APP2, APP13 (IPTC) y COM (comentarios)
            let isMetadataSegment = marker == 0xE1 || marker == 0xE2 || marker == 0xED || marker == 0xFE
            if !isMetadataSegment {
                output.append(0xFF)
                output.append(marker)
                output.append(contentsOf: bytes[index..<(index + length)])
            }

            index += length
        }

        return SanitizedPhoto(sanitizedData: Data(output))
    }
}

public struct IdentificationCandidate: Sendable, Equatable {
    public let species: Species
    public let confidence: Double
    public let referenceImageURL: URL?

    public init(species: Species, confidence: Double, referenceImageURL: URL? = nil) {
        self.species = species
        self.confidence = min(max(confidence, 0.0), 1.0)
        self.referenceImageURL = referenceImageURL
    }

    public var confidencePercent: Int {
        Int((confidence * 100.0).rounded())
    }
}

public struct IdentificationResult: Sendable, Equatable {
    public static let maxCandidates = 5
    public static let lowConfidenceThreshold = 0.30

    public let candidates: [IdentificationCandidate]
    public let providerName: String

    public init(candidates: [IdentificationCandidate], providerName: String) {
        self.candidates = Array(
            candidates
                .sorted { $0.confidence > $1.confidence }
                .prefix(Self.maxCandidates)
        )
        self.providerName = providerName
    }

    public var isLowConfidence: Bool {
        guard let top = candidates.first else { return true }
        return top.confidence < Self.lowConfidenceThreshold
    }
}

/// Puerto de identificación por foto: solo recibe fotos ya limpiadas de metadatos.
public protocol PlantIdentifier: Sendable {
    func identify(photo: SanitizedPhoto) async throws -> IdentificationResult
}

public enum CareGuideSource: String, Sendable, Equatable, Codable {
    case localCatalog
    case cachedAI
    case remoteAI
}

public struct CareGuide: Sendable, Equatable, Codable {
    public let speciesScientificName: String
    public let lightSummary: String
    public let wateringSummary: String
    public let humiditySummary: String
    public let temperatureSummary: String
    public let toxicToPets: Bool
    public var source: CareGuideSource

    public init(
        speciesScientificName: String,
        lightSummary: String,
        wateringSummary: String,
        humiditySummary: String,
        temperatureSummary: String,
        toxicToPets: Bool,
        source: CareGuideSource = .remoteAI
    ) {
        self.speciesScientificName = speciesScientificName
        self.lightSummary = lightSummary
        self.wateringSummary = wateringSummary
        self.humiditySummary = humiditySummary
        self.temperatureSummary = temperatureSummary
        self.toxicToPets = toxicToPets
        self.source = source
    }

    enum CodingKeys: String, CodingKey {
        case speciesScientificName
        case lightSummary
        case wateringSummary
        case humiditySummary
        case temperatureSummary
        case toxicToPets
        case source
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.speciesScientificName = try container.decode(String.self, forKey: .speciesScientificName)
        self.lightSummary = try container.decode(String.self, forKey: .lightSummary)
        self.wateringSummary = try container.decode(String.self, forKey: .wateringSummary)
        self.humiditySummary = try container.decode(String.self, forKey: .humiditySummary)
        self.temperatureSummary = try container.decode(String.self, forKey: .temperatureSummary)
        self.toxicToPets = try container.decode(Bool.self, forKey: .toxicToPets)
        self.source = try container.decodeIfPresent(CareGuideSource.self, forKey: .source) ?? .remoteAI
    }
}

/// Puerto de ficha de cuidados: solo recibe el nombre científico de la especie (nunca fotos ni ubicación).
public protocol CareGuideProvider: Sendable {
    func careGuide(forScientificName scientificName: String) async throws -> CareGuide
}
