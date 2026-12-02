import SwiftUI

/// Read-only recipe presentation shared by the full app and App Clip.
struct XBloomPassportCard: View {
    let coffeeName: String
    let method: String
    let dose: String
    let water: String
    let temperature: String

    private var supportsPourOver: Bool {
        ["v60", "pour-over", "pour over"].contains { method.localizedCaseInsensitiveContains($0) }
    }
    private func number(_ value: String) -> Double? {
        value.split(whereSeparator: { !$0.isNumber && $0 != "." }).first.flatMap { Double($0) }
    }
    private var volumes: [Int]? {
        guard let grams = number(dose), let total = number(water),
              (1...18).contains(grams), (3...500).contains(total) else { return nil }
        let bloom = min(Int((grams * 2.5).rounded()), Int(total) - 2)
        let remaining = Int(total) - bloom
        return [bloom, remaining / 2, remaining - remaining / 2]
    }
    var body: some View {
        if supportsPourOver, let volumes {
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 14) {
                    Text(coffeeName).font(.subheadline).foregroundStyle(.secondary)
                    Text(clipText("Suggested Omni Dripper recipe", arabic: "وصفة مقترحة لـ Omni Dripper")).font(.caption).foregroundStyle(.secondary)
                    Text(clipText("Grind 62 · Spiral · Flow 3.0 ml/s · Speed 100 RPM", arabic: "طحن ٦٢ · حلزوني · تدفق ٣٫٠ مل/ث · سرعة ١٠٠ دورة/دقيقة")).font(.subheadline)
                    ForEach(Array(volumes.enumerated()), id: \.offset) { index, volume in
                        HStack(alignment: .top) {
                            Text(index == 0 ? clipText("Bloom", arabic: "التفتح") : clipText("Pour \(index + 1)", arabic: "الصب \(index + 1)")).fontWeight(.semibold)
                            Spacer()
                            Text(clipText("\(volume) ml · \(index == 0 ? 40 : index == 1 ? 10 : 0) s pause", arabic: "\(volume) مل · توقف \(index == 0 ? 40 : index == 1 ? 10 : 0) ث"))
                        }.font(.subheadline)
                    }
                    Text(clipText("Vibration on for bloom only. Place a rinsed filter in the Omni Dripper, add beans and place your cup. Enter this recipe in the xBloom app, then start on the machine. xBloom handles grinding and pouring.", arabic: "الاهتزاز مفعّل للتفتح فقط. ضع فلترًا مشطوفًا في Omni Dripper، أضف الحبوب ثم ضع كوبك. أدخل هذه الوصفة في تطبيق xBloom وابدأ التشغيل من الجهاز. يتولى xBloom الطحن والصب." )).font(.callout)
                    Text(clipText("Suggested starting settings; not yet tested on this coffee with xBloom. Customize in Talla’s Brew tab.", arabic: "إعدادات بداية مقترحة؛ لم تُختبر بعد مع هذه القهوة على xBloom. يمكنك تخصيصها من تبويب التحضير في تله."))
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(.top, 12)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Label(clipText("xBloom Studio recipe", arabic: "وصفة xBloom Studio"), systemImage: "cup.and.saucer.fill")
                        .font(.headline)
                    Text("\(dose) · \(water) · \(temperature)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityIdentifier("passport.xbloom.recipe")
        }
    }
}
