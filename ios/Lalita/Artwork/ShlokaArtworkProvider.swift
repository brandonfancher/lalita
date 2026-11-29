import UIKit

/// Artwork for a shloka, shown on its page, beside it while chanting, and on the lock screen.
///
/// The website draws its artwork with React components rather than image
/// files, so none ships with the app yet. `artDataUri()` in
/// `src/lib/og/art.tsx` already renders any of them to a standalone SVG; export
/// those to PDF or PNG and add them to the asset catalog as `art-001` and so on,
/// and ``BundledArtworkProvider`` picks them up with no other changes.
@MainActor
protocol ShlokaArtworkProvider {
    func image(for shlokaID: String) -> UIImage?
}

struct BundledArtworkProvider: ShlokaArtworkProvider {
    func image(for shlokaID: String) -> UIImage? {
        UIImage(named: "art-\(shlokaID)")
    }
}
