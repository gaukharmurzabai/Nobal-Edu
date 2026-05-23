import SwiftUI

/// Navigator UI — `DS` токендеріне негізделген (Figma dark-first).
enum NavigatorTheme {
    static let successGreen = DS.ColorToken.successGreen
    static let urgentRed = DS.ColorToken.urgentRed
    static let pageBackground = DS.ColorToken.groupedCanvas
    static let chipBackground = DS.ColorToken.cardBackground
    static let cardSurface = DS.ColorToken.cardBackground
    static let cardBorder = DS.ColorToken.cardStroke.opacity(0.35)
    static let heroScrim = DS.ColorToken.heroScrim

    enum Metrics {
        static let cardRadius: CGFloat = DS.Metrics.cardRadius
        static let imageRadius: CGFloat = 16
        static let sheetTopRadius: CGFloat = 28
        static let horizontalPadding: CGFloat = 20
        /// University detail: 10pt слева и 10pt справа (контент внутри белой карточки).
        static let detailContentHorizontalPadding: CGFloat = 10
        static let catalogImageHeight: CGFloat = DS.Metrics.catalogImageHeight
        static let detailHeroHeight: CGFloat = 260
        /// Hero мен ақ sheet арасындағы үналасу (макет KBTU).
        static let detailSheetOverlap: CGFloat = 24
        static let detailSheetTopPadding: CGFloat = 12
        /// Rank badge жолы — rank жоқ ВУЗ-та да бос орын сақталады.
        static let detailRankRowHeight: CGFloat = 36
        /// Атау ↔ мекенжай (identityRow ішінде).
        static let detailIdentityTextSpacing: CGFloat = 12
        /// Мекенжай ↔ статистика карточкалары.
        static let detailIdentityToStatsSpacing: CGFloat = 24
        /// Логотип ↔ атау бағаны.
        static let detailIdentityColumnSpacing: CGFloat = 16
        static let detailSectionSpacing: CGFloat = 20
        static let detailBlockSpacing: CGFloat = 12
        /// Только Y: отступ «назад» под safe area (меньше = выше).
        static let detailHeroBarTopPadding: CGFloat = 4
        /// Только X: отступ hero-кнопок от края экрана (10–15 pt).
        static let detailHeroBarHorizontalPadding: CGFloat = 16
        static let detailHeroBarButtonSize: CGFloat = 42
        /// Отступ под «Выбрать» (без лишней белой полосы).
        static let detailSheetBottomPadding: CGFloat = 12
    }
}
