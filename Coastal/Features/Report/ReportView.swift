import SwiftUI
import SwiftData
import CoastalCore

struct ReportView: View {
    @Binding var selection: Tab

    @Environment(\.contentBundle) private var contentBundle
    @Environment(\.speciesClassifier) private var speciesClassifier
    @Environment(\.sightingUploader) private var sightingUploader
    @Environment(\.currentUserID) private var userID
    @Environment(\.modelContext) private var context

    @State private var model = ReportFlowViewModel()
    @State private var location = LocationProvider()

    var body: some View {
        Group {
            if model.didSave {
                SaveConfirmationView { model.reset() }
            } else {
                stepContent
                    .safeAreaInset(edge: .bottom) { navBar }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { model.configure(bundle: contentBundle) }
        .onChange(of: contentBundle) { _, bundle in model.configure(bundle: bundle) }
        .alert("Report not saved", isPresented: Binding(
            get: { model.saveError != nil }, set: { if !$0 { model.saveError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.saveError ?? "")
        }
    }

    @ViewBuilder private var stepContent: some View {
        switch model.step {
        case .capture:
            CaptureStepView(model: model, location: location)
        case .identify:
            IdentifyStepView(model: model, onAskAssistant: { selection = .assistant })
                .task { await model.runClassifier(speciesClassifier) }
        case .assess:
            AssessStepView(model: model)
        case .whatToDo:
            WhatToDoStepView(model: model)
        }
    }

    private var title: String {
        switch model.step {
        case .capture: return "Capture"
        case .identify: return "Identify"
        case .assess: return "Assess"
        case .whatToDo: return "What to do"
        }
    }

    private var navBar: some View {
        GlassEffectContainer(spacing: 12) {
            HStack {
                if model.step != .capture {
                    Button("Back") { back() }
                        .buttonStyle(.glass)
                        .controlSize(.large)
                }
                Spacer()
                Button(model.step == .whatToDo ? "Save report" : "Next") {
                    next()
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.conservationGreen)
                .controlSize(.large)
                .disabled(!canAdvance)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    private var canAdvance: Bool {
        switch model.step {
        case .identify: return model.canAdvanceFromIdentify
        default: return true
        }
    }

    private func back() {
        if let prev = ReportFlowViewModel.Step(rawValue: model.step.rawValue - 1) {
            model.step = prev
        }
    }

    private func next() {
        if model.step == .whatToDo {
            model.save(context: context, photoStore: PhotoStore(), reporterUserID: userID)
            if model.didSave {
                Task { await SyncCoordinator.syncPending(context: context, uploader: sightingUploader, userID: userID) }
            }
            return
        }
        if model.step == .assess { model.resolveProtocol() }
        if let nextStep = ReportFlowViewModel.Step(rawValue: model.step.rawValue + 1) {
            model.step = nextStep
        }
    }
}
