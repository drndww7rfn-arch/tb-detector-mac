//
//  TuberculosisPredictionManager.swift
//  TbDetector
//
//  Created by Chris on 02/06/26.
//

import Foundation
import Vision
import CoreML
import AppKit

enum TuberculosisPredictionError: LocalizedError {
    case invalidImage
    case modelLoadingFailed
    case predictionFailed
    case noResults

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "No se pudo leer la imagen seleccionada."
        case .modelLoadingFailed:
            return "No se pudo cargar el modelo de Core ML."
        case .predictionFailed:
            return "No se pudo procesar la imagen."
        case .noResults:
            return "El modelo no devolvió resultados válidos."
        }
    }
}

struct TuberculosisPredictionResult: Sendable {
    let diagnosis: String
}

final class TuberculosisPredictionManager: @unchecked Sendable {

    static let shared = TuberculosisPredictionManager()

    private let visionModel: VNCoreMLModel

    private init() {
        do {
            let configuration = MLModelConfiguration()
            configuration.computeUnits = .all

            let coreMLModel = try TuberculosisClassifier(configuration: configuration).model
            self.visionModel = try VNCoreMLModel(for: coreMLModel)
        } catch {
            fatalError("Error cargando TuberculosisClassifier.mlmodel: \(error.localizedDescription)")
        }
    }

    func predict(from imageURL: URL) async throws -> TuberculosisPredictionResult {
        // First, hop to the main actor to access NSImage APIs safely in Swift 6
        let cgImage: CGImage = try await MainActor.run { () -> CGImage in
            guard let nsImage = NSImage(contentsOf: imageURL),
                  let cg = nsImage.cgImageForVision else {
                throw TuberculosisPredictionError.invalidImage
            }
            return cg
        }

        // Now do the ML work off the main actor
        return try await Task.detached(priority: .userInitiated) { [visionModel] in
            let request = VNCoreMLRequest(model: visionModel)
            request.imageCropAndScaleOption = .centerCrop

            let handler = VNImageRequestHandler(
                cgImage: cgImage,
                orientation: .up,
                options: [:]
            )

            do {
                try handler.perform([request])
            } catch {
                throw TuberculosisPredictionError.predictionFailed
            }

            guard let observations = request.results as? [VNClassificationObservation],
                  let bestResult = observations.max(by: { $0.confidence < $1.confidence }) else {
                throw TuberculosisPredictionError.noResults
            }

            return TuberculosisPredictionResult(
                diagnosis: bestResult.identifier
            )
        }.value
    }
}

private extension NSImage {
    @MainActor
    var cgImageForVision: CGImage? {
        var proposedRect = CGRect(
            origin: .zero,
            size: self.size
        )

        return self.cgImage(
            forProposedRect: &proposedRect,
            context: nil,
            hints: nil
        )
    }
}
