//
//  SettingsView.swift
//  165AxionaraMindflow
//

import SwiftUI
import UIKit
import StoreKit

struct SettingsView: View {
    @EnvironmentObject private var progress: AppProgressStore
    @State private var showResetConfirm = false

    private var versionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return "Version \(version)"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LayeredBackground()
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 22) {
                        MindflowSectionHeader(
                            title: "Your stats",
                            subtitle: "Everything is stored on this device."
                        )

                        MindflowCard(cornerRadius: 20, padding: 4) {
                            VStack(spacing: 0) {
                                statRow(
                                    icon: "play.circle.fill",
                                    title: "Activities played",
                                    value: "\(progress.totalActivitiesPlayed)"
                                )
                                Divider().background(Color.appTextSecondary.opacity(0.15))
                                statRow(
                                    icon: "star.circle.fill",
                                    title: "Stars earned",
                                    value: "\(progress.totalStarsEarned)"
                                )
                                Divider().background(Color.appTextSecondary.opacity(0.15))
                                statRow(
                                    icon: "clock.fill",
                                    title: "Total play time",
                                    value: progress.formattedPlayTime()
                                )
                            }
                            .padding(.vertical, 4)
                        }

                        MindflowSectionHeader(
                            title: "Support",
                            subtitle: "Policies, rating, and help."
                        )

                        VStack(spacing: 12) {
                            settingsLink(
                                icon: "star.bubble.fill",
                                title: "Rate Us",
                                tint: Color.appAccent
                            ) {
                                AppFeedback.tap()
                                rateApp()
                            }

                            settingsLink(
                                icon: "hand.raised.fill",
                                title: "Privacy Policy",
                                tint: Color.appPrimary
                            ) {
                                AppFeedback.tap()
                                openPolicy()
                            }

                            settingsLink(
                                icon: "doc.text.fill",
                                title: "Terms of Use",
                                tint: Color.appPrimary.opacity(0.92)
                            ) {
                                AppFeedback.tap()
                                openTerms()
                            }

                           
                        }

                        MindflowCard(cornerRadius: 18, padding: 0) {
                            Button(role: .destructive) {
                                AppFeedback.tap()
                                showResetConfirm = true
                            } label: {
                                HStack(spacing: 14) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .fill(Color.red.opacity(0.18))
                                            .frame(width: 44, height: 44)
                                        Image(systemName: "arrow.counterclockwise.circle.fill")
                                            .font(.system(size: 20, weight: .semibold))
                                            .foregroundStyle(Color.red.opacity(0.92))
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Reset All Progress")
                                            .font(.headline)
                                            .foregroundStyle(Color.red.opacity(0.95))
                                        Text("Removes stars, unlocks, and streak")
                                            .font(.caption)
                                            .foregroundStyle(Color.appTextSecondary)
                                    }
                                    Spacer()
                                }
                                .padding(14)
                            }
                            .buttonStyle(.plain)
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Color.red.opacity(0.25), lineWidth: 1)
                        )

                        Text(versionText)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(Color.appTextSecondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 8)
                    }
                    .padding(20)
                    .padding(.bottom, 96)
                }
                .scrollIndicators(.hidden)
                .navigationTitle("Settings")
                .navigationBarTitleDisplayMode(.large)
                .toolbarBackground(.hidden, for: .navigationBar)
                .background(Color.clear)
                .alert("Reset All Progress", isPresented: $showResetConfirm) {
                    Button("Cancel", role: .cancel) {
                        AppFeedback.tap()
                    }
                    Button("Reset", role: .destructive) {
                        AppFeedback.majorAction()
                        progress.resetAll()
                    }
                } message: {
                    Text("This removes every saved star and unlock. This cannot be undone.")
                }
            }
        }
        .background(Color.clear)
    }

    private func statRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.appAccent)
                .frame(width: 36, alignment: .center)
            Text(title)
                .font(.body)
                .foregroundStyle(Color.appTextSecondary)
            Spacer()
            Text(value)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.appTextPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func settingsLink(icon: String, title: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            MindflowCard(cornerRadius: 18, padding: 14) {
                MindflowIconRow(
                    systemImage: icon,
                    title: title,
                    subtitle: nil,
                    tint: tint,
                    showChevron: true
                )
            }
        }
        .buttonStyle(.plain)
    }

    private func openPolicy() {
        if let url = URL(string: AppExternalLink.privacyPolicy.urlString) {
            UIApplication.shared.open(url)
        }
    }

    private func openTerms() {
        if let url = URL(string: AppExternalLink.termsOfUse.urlString) {
            UIApplication.shared.open(url)
        }
    }

    

    private func rateApp() {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            SKStoreReviewController.requestReview(in: windowScene)
        }
    }
}
