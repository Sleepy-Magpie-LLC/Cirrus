import Testing
import SwiftUI
@testable import Cirrus

@MainActor
struct DesignSystemTests {
    // MARK: - Badge

    @Test func statusBadgeVariantsUseStatusColors() {
        #expect(Badge.tint(for: .success) == .green)
        #expect(Badge.tint(for: .destructive) == .red)
        #expect(Badge.tint(for: .warning) == .orange)
        #expect(Badge.tint(for: .info) == .yellow)
    }

    @Test func neutralBadgesUsePrimaryText() {
        #expect(Badge.foreground(for: .secondary) == .primary)
        #expect(Badge.foreground(for: .outline) == .primary)
        #expect(Badge.background(for: .outline) == .clear)
    }

    @Test func tintedBadgeTextMatchesTint() {
        #expect(Badge.foreground(for: .success) == .green)
        #expect(Badge.foreground(for: .destructive) == .red)
    }

    // MARK: - Button style

    @Test func primaryButtonUsesAccentByDefault() {
        #expect(ShadcnButtonStyle.fill(for: .primary) == .accentColor)
        #expect(ShadcnButtonStyle.foreground(for: .primary) == .white)
    }

    @Test func primaryButtonHonorsTint() {
        #expect(ShadcnButtonStyle.fill(for: .primary, tint: .green) == .green)
    }

    @Test func destructiveButtonIsRed() {
        #expect(ShadcnButtonStyle.fill(for: .destructive) == .red)
        #expect(ShadcnButtonStyle.foreground(for: .destructive) == .white)
    }

    @Test func onlyOutlineButtonsHaveBorder() {
        #expect(ShadcnButtonStyle.hasBorder(.outline))
        #expect(!ShadcnButtonStyle.hasBorder(.primary))
        #expect(!ShadcnButtonStyle.hasBorder(.ghost))
        #expect(!ShadcnButtonStyle.hasBorder(.secondary))
        #expect(!ShadcnButtonStyle.hasBorder(.destructive))
    }

    @Test func ghostButtonHasNoFill() {
        #expect(ShadcnButtonStyle.fill(for: .ghost) == .clear)
    }

    // MARK: - StatusBadge pill

    @Test func statusBadgeDefaultsToIconStyle() {
        let badge = StatusBadge(status: .success)
        #expect(badge.style == .icon)
    }

    @Test(arguments: [
        (JobStatus.idle, BadgeVariant.secondary),
        (.running, .info),
        (.success, .success),
        (.failed, .destructive),
        (.canceled, .warning),
        (.interrupted, .warning),
    ])
    func statusBadgeMapsToBadgeVariant(status: JobStatus, variant: BadgeVariant) {
        #expect(StatusBadge(status: status, style: .pill).badgeVariant == variant)
    }

    @Test func pillVariantTintMatchesIconColor() {
        for status in [JobStatus.running, .success, .failed, .canceled, .interrupted] {
            let badge = StatusBadge(status: status, style: .pill)
            #expect(Badge.tint(for: badge.badgeVariant) == badge.color)
        }
    }
}
