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
                                Label("No specific protocol available", systemImage: "info.circle.fill")
                                    .font(AppFont.body.weight(.semibold))
                                Text("No response protocol is on file for this selection. Your report will be saved and reviewed by a coordinator.")
                                    .font(AppFont.body).foregroundStyle(.secondary)
                                Link(destination: URL(string: "tel://8884043922")!) {
                                    Label("Call FWC Wildlife Alert (888-404-3922)", systemImage: "phone.fill")
                                        .font(AppFont.body.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                }
                                .buttonStyle(.glassProminent)
                                .tint(Theme.oceanTeal)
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
