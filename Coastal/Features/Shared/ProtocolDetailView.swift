import SwiftUI
import CoastalCore

/// Displays one response protocol: urgency banner, do's,
/// don'ts, and a tap-to-call contact. Reused by Encyclopedia and the Report
/// "What to do" step. Content is summarized from the official sources in docs/SOURCES.md.
struct ProtocolDetailView: View {
    let responseProtocol: ResponseProtocol

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            banner

            section(title: "Do", systemImage: "checkmark.circle.fill",
                    color: Theme.conservationGreen, items: responseProtocol.dos)
            section(title: "Don't", systemImage: "xmark.circle.fill",
                    color: Theme.urgent, items: responseProtocol.donts)

            callButton
        }
    }

    private var banner: some View {
        HStack(spacing: 10) {
            Image(systemName: Theme.symbol(for: responseProtocol.urgency))
                .font(.title2)
            Text(Theme.label(for: responseProtocol.urgency))
                .font(AppFont.title)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.color(for: responseProtocol.urgency),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func section(title: String, systemImage: String, color: Color, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage)
                .font(AppFont.body.weight(.semibold))
                .foregroundStyle(color)
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Text("•").foregroundStyle(color)
                    Text(item).font(AppFont.body)
                }
            }
        }
    }

    @ViewBuilder private var callButton: some View {
        let digits = responseProtocol.contactPhone.filter { $0.isNumber }
        if let url = URL(string: "tel://\(digits)") {
            Link(destination: url) {
                Label("Call \(responseProtocol.contactName) (\(responseProtocol.contactPhone))",
                      systemImage: "phone.fill")
                    .font(AppFont.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.glassProminent)
            .tint(Theme.color(for: responseProtocol.urgency))
        }
    }
}
