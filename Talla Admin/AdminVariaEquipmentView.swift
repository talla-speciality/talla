import SwiftUI

struct AdminVariaEquipmentView: View {
    private struct Equipment: Identifiable {
        let id: String
        let name: String
        let category: String
        let support: String
        let detail: String
        let icon: String
        let tint: Color
    }

    private let equipment: [Equipment] = [
        Equipment(id: "aku", name: "AKU Pro / Mini / Micro", category: "Bluetooth scale", support: "Live integration", detail: "Weight, derived flow, tare, and brew timer are supported in the customer Talla app. Firmware updates stay in the Varia App.", icon: "scalemass.fill", tint: TallaAdminStyle.success),
        Equipment(id: "orbi", name: "ORBI", category: "Connected brewer", support: "Recipe companion", detail: "Talla recipes and equipment notes can reference ORBI. Recipe sync and brewer controls remain in the Varia App until a public partner API is available.", icon: "cup.and.saucer.fill", tint: TallaAdminStyle.caramel),
        Equipment(id: "vs4", name: "VS4", category: "Electric grinder", support: "Manual equipment", detail: "Store the grinder and grind setting with a shot. Talla does not remotely control the mains-powered grinder.", icon: "dial.medium", tint: TallaAdminStyle.caramel),
        Equipment(id: "vs6", name: "VS6", category: "Modular electric grinder", support: "Manual equipment", detail: "Store the grinder, burr configuration, speed, and grind setting with a shot. Remote grinder control is not enabled.", icon: "dial.medium", tint: TallaAdminStyle.caramel)
    ]

    @AppStorage("talla.admin.varia.catalogEnabled") private var catalogEnabled = true
    @AppStorage("talla.admin.varia.featuredEquipmentID") private var featuredEquipmentID = "aku"

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Varia equipment", systemImage: "shippingbox.and.arrow.backward.fill")
                        .font(.title3.bold())
                        .foregroundStyle(TallaAdminStyle.espresso)
                    Text("Keep internal Varia compatibility and equipment guidance visible to the Talla team.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }

            Section("Admin preferences") {
                Toggle("Show Varia equipment guidance", isOn: $catalogEnabled)
                Picker("Featured equipment in this Admin workspace", selection: $featuredEquipmentID) {
                    ForEach(equipment) { item in
                        Text(item.name).tag(item.id)
                    }
                }
                Text("These preferences are stored on this Admin device. Shopify product pricing, inventory, and variants remain managed from Products; customer app content is published through the existing content controls.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Compatibility matrix") {
                ForEach(equipment) { item in
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(spacing: 12) {
                            Image(systemName: item.icon)
                                .foregroundStyle(item.tint)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.headline)
                                Text(item.category).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(item.support)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(item.tint)
                                .multilineTextAlignment(.trailing)
                        }
                        Text(item.detail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 5)
                }
            }

            Section("Operational notes") {
                Label("AKU pairing is performed from the customer Talla app.", systemImage: "iphone.and.arrow.forward")
                Label("Firmware updates and ORBI recipe sync use the Varia App.", systemImage: "arrow.triangle.2.circlepath")
                Label("Use Products for Shopify pricing, inventory, and product variants.", systemImage: "bag.fill")
            }
        }
        .adminBackground()
        .navigationTitle("Varia equipment")
    }
}
