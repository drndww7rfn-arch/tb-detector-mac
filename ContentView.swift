//
//  ContentView.swift
//  TbDetector
//
//  Created by Chris on 02/06/26.
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {

    @StateObject private var viewModel = RadiographyViewModel()

    var body: some View {
        VStack(spacing: 24) {
            headerSection

            HStack(alignment: .top, spacing: 24) {
                dropZoneSection
                resultSection
            }

            actionButtons
        }
        .padding(28)
        .frame(minWidth: 900, minHeight: 620)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var headerSection: some View {
        VStack(spacing: 8) {
            Text("Clasificador de Radiografía Pulmonar")
                .font(.system(size: 30, weight: .bold, design: .rounded))

            Text("Carga una imagen JPEG o PNG para analizarla mediante IA local.")
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var dropZoneSection: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))

                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(
                        viewModel.isDropTargeted ? Color.accentColor : Color.secondary.opacity(0.35),
                        style: StrokeStyle(lineWidth: 2, dash: [8, 6])
                    )

                if let selectedImage = viewModel.selectedImage {
                    Image(nsImage: selectedImage)
                        .resizable()
                        .scaledToFit()
                        .padding(16)
                        .transition(.opacity)
                } else {
                    VStack(spacing: 14) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 52, weight: .regular))
                            .foregroundStyle(.secondary)

                        Text("Arrastra y suelta una radiografía aquí")
                            .font(.headline)

                        Text("Formatos compatibles: JPEG y PNG")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Button {
                            viewModel.openImagePicker()
                        } label: {
                            Label("Seleccionar Imagen", systemImage: "folder")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .padding(.top, 4)
                    }
                    .padding()
                }
            }
            .frame(minWidth: 480, minHeight: 390)
            .onDrop(
                of: [UTType.fileURL.identifier],
                isTargeted: $viewModel.isDropTargeted
            ) { providers in
                viewModel.handleDrop(providers: providers)
            }

            if viewModel.selectedImage != nil {
                Button {
                    viewModel.openImagePicker()
                } label: {
                    Label("Cambiar Imagen", systemImage: "photo")
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var resultSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Resultado")
                .font(.title2.bold())

            VStack(alignment: .leading, spacing: 18) {
                if viewModel.isAnalyzing {
                    HStack(spacing: 12) {
                        ProgressView()
                            .controlSize(.regular)

                        Text("Analizando radiografía...")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else if let diagnosisText = viewModel.diagnosisText {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Diagnóstico final")
                            .font(.headline)
                            .foregroundStyle(.secondary)

                        Text(diagnosisText)
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .foregroundStyle(colorForDiagnosis(diagnosisText))
                            .multilineTextAlignment(.leading)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Image(systemName: "waveform.path.ecg.rectangle")
                            .font(.system(size: 42))
                            .foregroundStyle(.secondary)

                        Text("Sin análisis todavía")
                            .font(.title3.bold())

                        Text("Selecciona una imagen y presiona “Analizar Radiografía” para obtener el diagnóstico.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if let errorMessage = viewModel.errorMessage {
                    Divider()

                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, minHeight: 250, alignment: .topLeading)
            .background(Color(nsColor: .controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

            Spacer()

            Text("Este resultado es generado automáticamente por un modelo de aprendizaje automático y debe ser validado por un profesional de la salud.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(minWidth: 320, maxWidth: .infinity, minHeight: 390)
    }

    private var actionButtons: some View {
        HStack(spacing: 14) {
            Button {
                viewModel.analyzeRadiography()
            } label: {
                Label("Analizar Radiografía", systemImage: "brain.head.profile")
                    .frame(minWidth: 210)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(!viewModel.canAnalyze)

            Button {
                viewModel.clear()
            } label: {
                Label("Limpiar", systemImage: "arrow.counterclockwise")
                    .frame(minWidth: 120)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(viewModel.selectedImage == nil && viewModel.diagnosisText == nil)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private func colorForDiagnosis(_ diagnosis: String) -> Color {
        let normalizedDiagnosis = diagnosis
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        if normalizedDiagnosis.contains("tuberculosis") {
            return .red
        }

        if normalizedDiagnosis.contains("sano") {
            return .green
        }

        return .primary
    }
}

#Preview {
    ContentView()
}
