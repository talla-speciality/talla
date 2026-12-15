import SwiftUI

struct CartDrawerView: View {
    let scrimColor: Color
    let primaryTextColor: Color
    let secondaryTextColor: Color
    let elevatedSurfaceColor: Color
    let accentColor: Color
    let hasItems: Bool
    let isGiftOrder: Bool
    let emptyState: AnyView
    let reviewContent: AnyView
    let footerContent: AnyView
    let closeAction: () -> Void

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                scrimColor
                    .ignoresSafeArea()
                    .onTapGesture {
                        closeAction()
                    }

                VStack(alignment: .leading, spacing: TallaTheme.Page.spacing) {
                    Capsule()
                        .fill(primaryTextColor.opacity(0.2))
                        .frame(width: 54, height: 5)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 6)

                    HStack {
                        Text(AppLocalization.text("your_cart", fallback: "YOUR BAG"))
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .tracking(AppLocalization.letterSpacing(1))
                            .foregroundColor(TallaTheme.Colors.ink)

                        Spacer()

                        Button(action: closeAction) {
                            Image(systemName: "xmark")
                                .font(TallaTheme.Icons.action)
                                .foregroundColor(secondaryTextColor)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(AppLocalization.text("close", fallback: "Close"))
                    }

                    if hasItems {
                        ScrollViewReader { proxy in
                            ScrollView(showsIndicators: false) {
                                VStack(alignment: .leading, spacing: TallaTheme.Page.spacing) {
                                    reviewContent
                                }
                                .padding(.bottom, 16)
                            }
                            .onChange(of: isGiftOrder) { _, enabled in
                                guard enabled else { return }
                                DispatchQueue.main.async {
                                    withAnimation(.easeInOut(duration: 0.25)) {
                                        proxy.scrollTo("cart.gift.fields", anchor: .center)
                                    }
                                }
                            }
                            .frame(maxHeight: .infinity)
                        }

                        Divider()
                            .overlay(accentColor.opacity(0.18))

                        footerContent
                            .padding(.bottom, max(geometry.safeAreaInsets.bottom - 6, 0))
                    } else {
                        emptyState
                        Spacer(minLength: 0)
                    }
                }
                .padding(TallaTheme.Page.inset)
                .frame(maxWidth: min(geometry.size.width - 24, 560))
                .frame(height: min(geometry.size.height * 0.82, 720), alignment: .top)
                .background(elevatedSurfaceColor)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .shadow(color: Color.black.opacity(0.18), radius: 28, x: 0, y: -8)
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
            }
        }
        // Keep the drawer's layout stable while the system keyboard is shown.
        // Without this, GeometryReader receives the keyboard-reduced height and
        // the fixed drawer height collapses when any cart field gains focus.
        .ignoresSafeArea(.keyboard)
    }
}
