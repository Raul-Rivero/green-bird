import SwiftUI
import CoastalCore

struct AssessStepView: View {
    @Bindable var model: ReportFlowViewModel

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let species = model.selectedSpecies {
                        Text("What condition is the \(species.commonName) in?")
                            .font(AppFont.title)
                    } else {
                        Text("What condition is it in?").font(AppFont.title)
                    }
                    ForEach(Condition.allCases, id: \.self) { condition in
                        Button {
                            model.condition = condition
                        } label: {
                            HStack {
                                Text(Theme.displayName(for: condition))
                                    .foregroundStyle(.primary)
                                Spacer()
                                if model.condition == condition {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Theme.conservationGreen)
                                }
                            }
                            .padding()
                            .background(Color(.systemBackground),
                                        in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .padding(20)
            }
        }
    }
}
