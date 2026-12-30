import Foundation
import MapKit

final class AtlasTileOverlay: MKTileOverlay {

    nonisolated let rootURL: URL

    init(rootURL: URL) {

        self.rootURL = rootURL

        super.init(urlTemplate: nil)

        tileSize = CGSize(
            width: 1024,
            height: 1024
        )

        minimumZ = 0
        maximumZ = 5

        canReplaceMapContent = true
    }

    nonisolated override func loadTile(
        at path: MKTileOverlayPath,
        result: @escaping @Sendable (Data?, Error?) -> Void
    ) {

        let url = rootURL
            .appendingPathComponent(String(path.z))
            .appendingPathComponent(String(path.x))
            .appendingPathComponent("\(path.y).png")

        DispatchQueue.global(qos: .userInitiated).async {

            do {

                let data = try Data(contentsOf: url)

                result(data, nil)

            } catch {

                result(nil, error)
            }
        }
    }
}
