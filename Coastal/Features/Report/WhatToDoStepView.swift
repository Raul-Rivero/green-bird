import SwiftUI
import CoastalCore

struct WhatToDoStepView: View {
    @Bindable var model: ReportFlowViewModel

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let proto = model.resolvedProtocol {
                        if let species = model.selectedSpecies {
                            Text("\(species.commonName) — \(Theme.displayName(for: model.condition))")
                                .font(AppFont.title)
                        }
                        ProtocolDetailView(responseProtocol: proto)
                    } else {
                        Card {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("No specific protocol found", systemImage: "info.circle.fill")
                                    .font(AppFont.body.weight(.semibold))
                                Text("Log the sighting and keep a safe distance. Contact FWC Wildlife Alert at 888-404-3922 if the animal appears in distress.")
                                    .font(AppFont.body).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
        .onAppear { model.resolveProtocol() }
    }
}
