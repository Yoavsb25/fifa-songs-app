import SwiftUI
import StoreKit

struct PaywallView: View {
    @State private var viewModel: PaywallViewModel
    @Environment(\.dismiss) private var dismiss

    private let features: [(icon: String, text: String)] = [
        ("infinity",           "Unlimited rounds per day"),
        ("music.note.list",    "Full FIFA 98–24 catalogue (500+ songs)"),
        ("chart.bar.fill",     "Stats & streaks (coming soon)"),
        ("calendar",           "Decade Mode — filter by era (coming soon)"),
        ("icloud.fill",        "Synced across your devices"),
    ]

    init(entitlementService: any EntitlementServiceProtocol) {
        _viewModel = State(initialValue: PaywallViewModel(entitlementService: entitlementService))
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header
                    featureList
                        .padding(.horizontal, 20)
                        .padding(.top, 24)
                    productSelector
                        .padding(.horizontal, 16)
                        .padding(.top, 24)
                    ctaButtons
                        .padding(.horizontal, 16)
                        .padding(.top, 20)
                    legalText
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .padding(.bottom, 32)
                }
            }

            // Close button
            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(width: 32, height: 32)
                            .background(AppColors.surface)
                            .clipShape(Circle())
                    }
                    .padding(.top, 16)
                    .padding(.trailing, 16)
                }
                Spacer()
            }
        }
        .task { await viewModel.load() }
        .onChange(of: viewModel.purchaseSuccess) { _, success in
            if success { dismiss() }
        }
    }

    // MARK: - Header

    private var header: some View {
        ZStack {
            RadialGradient(
                colors: [AppColors.amber.opacity(0.15), .clear],
                center: UnitPoint(x: 0.5, y: -0.1),
                startRadius: 0,
                endRadius: 280
            )
            .frame(height: 160)
            .ignoresSafeArea(edges: .top)

            VStack(spacing: 8) {
                Spacer().frame(height: 48)

                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [AppColors.amber, Color(red: 1.0, green: 0.584, blue: 0)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)
                    Image(systemName: "star.fill")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(.white)
                }

                Text("PITCH STAR PREMIUM")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppColors.amber)
                    .tracking(2)
                    .padding(.top, 4)

                Text("Unlock the full pitch")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(.white)
                    .tracking(-0.5)

                Spacer().frame(height: 8)
            }
        }
    }

    // MARK: - Feature List

    private var featureList: some View {
        VStack(spacing: 12) {
            ForEach(features, id: \.text) { feature in
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(AppColors.correct)
                    Text(feature.text)
                        .font(.system(size: 14))
                        .foregroundStyle(.white)
                    Spacer()
                }
            }
        }
        .padding(16)
        .background(AppColors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppColors.surfaceElevated, lineWidth: 1)
        )
    }

    // MARK: - Product Selector

    private var productSelector: some View {
        HStack(spacing: 10) {
            productCard(
                productID: ProductIDs.monthly,
                period: "Monthly",
                price: viewModel.monthlyProduct?.displayPrice ?? "$2.99",
                perUnit: "/ month",
                badge: nil,
                isSelected: viewModel.selectedProductID == ProductIDs.monthly
            )
            productCard(
                productID: ProductIDs.yearly,
                period: "Yearly",
                price: viewModel.yearlyProduct?.displayPrice ?? "$19.99",
                perUnit: "/ year",
                badge: "Save 44%",
                isSelected: viewModel.selectedProductID == ProductIDs.yearly
            )
        }
    }

    private func productCard(
        productID: String,
        period: String,
        price: String,
        perUnit: String,
        badge: String?,
        isSelected: Bool
    ) -> some View {
        Button {
            viewModel.selectedProductID = productID
        } label: {
            VStack(spacing: 6) {
                if let badge {
                    Text(badge)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(AppColors.amber)
                        .clipShape(Capsule())
                } else {
                    Spacer().frame(height: 18)
                }

                Text(period)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isSelected ? .white : AppColors.textSecondary)

                Text(price)
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundStyle(isSelected ? .white : AppColors.textSecondary)

                Text(perUnit)
                    .font(.system(size: 11))
                    .foregroundStyle(isSelected ? AppColors.textSecondary : AppColors.border)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isSelected ? AppColors.surfaceElevated : AppColors.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(isSelected ? AppColors.primary : AppColors.border, lineWidth: isSelected ? 1.5 : 1)
            )
        }
    }

    // MARK: - CTA Buttons

    private var ctaButtons: some View {
        VStack(spacing: 10) {
            Button {
                Task { await viewModel.purchase() }
            } label: {
                ZStack {
                    Text("Subscribe")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle((viewModel.isPurchasing || viewModel.isLoadingProducts) ? .clear : .white)
                    if viewModel.isPurchasing || viewModel.isLoadingProducts {
                        ProgressView()
                            .tint(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(AppColors.primary)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(viewModel.isPurchasing || viewModel.isRestoring || viewModel.isLoadingProducts || viewModel.selectedProduct == nil)

            Button {
                Task { await viewModel.restore() }
            } label: {
                ZStack {
                    Text("Restore Purchases")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(viewModel.isRestoring ? .clear : AppColors.textSecondary)
                    if viewModel.isRestoring {
                        ProgressView()
                            .tint(AppColors.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(AppColors.border, lineWidth: 1.5)
                )
            }
            .disabled(viewModel.isPurchasing || viewModel.isRestoring)

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.system(size: 12))
                    .foregroundStyle(AppColors.wrong)
                    .multilineTextAlignment(.center)
            }
        }
    }

    // MARK: - Legal

    private var legalText: some View {
        Text("Subscription renews automatically. Cancel anytime in App Store settings.")
            .font(.system(size: 10))
            .foregroundStyle(AppColors.border)
            .multilineTextAlignment(.center)
    }
}
