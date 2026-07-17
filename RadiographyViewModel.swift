//
//  RadiographyViewModel.swift
//  TbDetector
//
//  Created by Chris on 02/06/26.
//

import Foundation
import SwiftUI
import AppKit
import UniformTypeIdentifiers
import Combine

@MainActor
final class RadiographyViewModel: ObservableObject {

    @Published var selectedImage: NSImage?
    @Published var selectedImageURL: URL?
    @Published var diagnosisText: String?
    @Published var errorMessage: String?
    @Published var isAnalyzing = false
    @Published var isDropTargeted = false

    private let predictionManager: TuberculosisPredictionManager

    init(predictionManager: TuberculosisPredictionManager? = nil) {
        self.predictionManager = predictionManager ?? TuberculosisPredictionManager.shared
    }

    var canAnalyze: Bool {
        selectedImageURL != nil && !isAnalyzing
    }

    func openImagePicker() {
        let panel = NSOpenPanel()
        panel.title = "Seleccionar radiografía"
        panel.prompt = "Seleccionar"
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.jpeg, .png]

        if panel.runModal() == .OK,
           let url = panel.url {
            loadImage(from: url)
        }
    }

    func loadImage(from url: URL) {
        guard let image = NSImage(contentsOf: url) else {
            errorMessage = "No se pudo cargar la imagen seleccionada."
            return
        }

        selectedImage = image
        selectedImageURL = url
        diagnosisText = nil
        errorMessage = nil
    }

    func analyzeRadiography() {
        guard let selectedImageURL else {
            errorMessage = "Selecciona una imagen antes de analizar."
            return
        }

        isAnalyzing = true
        diagnosisText = nil
        errorMessage = nil

        Task {
            do {
                let result = try await predictionManager.predict(from: selectedImageURL)
                diagnosisText = result.diagnosis
            } catch {
                errorMessage = error.localizedDescription
            }

            isAnalyzing = false
        }
    }

    func clear() {
        selectedImage = nil
        selectedImageURL = nil
        diagnosisText = nil
        errorMessage = nil
        isAnalyzing = false
        isDropTargeted = false
    }

    func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else {
            return false
        }

        if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            provider.loadItem(
                forTypeIdentifier: UTType.fileURL.identifier,
                options: nil
            ) { [weak self] item, _ in
                guard let self else { return }

                let url: URL?

                if let data = item as? Data,
                   let urlString = String(data: data, encoding: .utf8) {
                    url = URL(string: urlString)
                } else if let droppedURL = item as? URL {
                    url = droppedURL
                } else {
                    url = nil
                }

                guard let url else { return }

                Task { @MainActor in
                    self.loadImage(from: url)
                }
            }

            return true
        }

        return false
    }
}

