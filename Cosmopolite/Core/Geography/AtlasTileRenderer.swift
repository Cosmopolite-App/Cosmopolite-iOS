import Foundation
import MapKit
import CoreGraphics
import ImageIO

nonisolated final class AtlasTileRenderer: MKOverlayRenderer {

    // MARK: - Properties

    private let rootURL: URL

    private let imageCache = NSCache<NSString, CGImage>()

    private let maxZoom = 5

    // MARK: - Initialization

    init(tileOverlay: AtlasTileOverlay) {

        self.rootURL = tileOverlay.rootURL

        super.init(overlay: tileOverlay)

        imageCache.totalCostLimit = 96 * 1024 * 1024
        imageCache.countLimit = 32
    }

    // MARK: - Drawing Availability

    override func canDraw(
        _ mapRect: MKMapRect,
        zoomScale: MKZoomScale
    ) -> Bool {

        true
    }

    // MARK: - Drawing

    override func draw(
        _ mapRect: MKMapRect,
        zoomScale: MKZoomScale,
        in context: CGContext
    ) {

        guard zoomScale > 0 else {
            return
        }

        let worldWidth = MKMapRect.world.size.width

        let estimatedZoom = log2(
            worldWidth * Double(zoomScale) / 256.0
        )

        let zoom = min(
            maxZoom,
            max(0, Int(ceil(estimatedZoom)))
        )

        let tileCount = 1 << zoom

        let tileMapSize =
            worldWidth / Double(tileCount)

        let firstX = Int(
            floor(mapRect.minX / tileMapSize)
        )

        let lastX = Int(
            ceil(mapRect.maxX / tileMapSize)
        ) - 1

        let firstY = max(
            0,
            Int(floor(mapRect.minY / tileMapSize))
        )

        let lastY = min(
            tileCount - 1,
            Int(ceil(mapRect.maxY / tileMapSize)) - 1
        )

        guard firstX <= lastX,
              firstY <= lastY
        else {
            return
        }

        context.saveGState()

        defer {
            context.restoreGState()
        }

        context.clip(to: rect(for: mapRect))

        context.interpolationQuality = .high
        context.setShouldAntialias(false)

        for x in firstX...lastX {

            for y in firstY...lastY {

                let wrappedX =
                    ((x % tileCount) + tileCount)
                    % tileCount

                guard let image = tileImage(
                    x: wrappedX,
                    y: y,
                    zoom: zoom
                ) else {
                    continue
                }

                let tileRect = MKMapRect(
                    x: Double(x) * tileMapSize,
                    y: Double(y) * tileMapSize,
                    width: tileMapSize,
                    height: tileMapSize
                )

                drawImage(
                    image,
                    in: rect(for: tileRect),
                    context: context
                )
            }
        }
    }

    // MARK: - Image Cache

    private func tileImage(
        x: Int,
        y: Int,
        zoom: Int
    ) -> CGImage? {

        let key = "\(zoom)/\(x)/\(y)" as NSString

        if let cachedImage = imageCache.object(
            forKey: key
        ) {

            return cachedImage
        }

        let url = rootURL
            .appendingPathComponent(String(zoom))
            .appendingPathComponent(String(x))
            .appendingPathComponent("\(y).png")

        guard let source = CGImageSourceCreateWithURL(
            url as CFURL,
            nil
        ) else {

            return nil
        }

        let options: [CFString: Any] = [

            kCGImageSourceShouldCache: true,

            kCGImageSourceShouldCacheImmediately: true
        ]

        guard let image = CGImageSourceCreateImageAtIndex(
            source,
            0,
            options as CFDictionary
        ) else {

            return nil
        }

        let cost = image.bytesPerRow * image.height

        imageCache.setObject(
            image,
            forKey: key,
            cost: cost
        )

        return image
    }

    // MARK: - Image Drawing

    private func drawImage(
        _ image: CGImage,
        in rect: CGRect,
        context: CGContext
    ) {

        context.saveGState()

        context.translateBy(
            x: rect.minX,
            y: rect.maxY
        )

        context.scaleBy(
            x: 1,
            y: -1
        )

        context.draw(
            image,
            in: CGRect(
                x: 0,
                y: 0,
                width: rect.width,
                height: rect.height
            )
        )

        context.restoreGState()
    }
}
