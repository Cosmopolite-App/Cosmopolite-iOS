import SwiftUI
import MapKit

struct CountriesMapView: UIViewRepresentable {

    // MARK: - Properties

    let highlightedCountryCodes: Set<String>

    // MARK: - Coordinator

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    // MARK: - Create Map

    func makeUIView(context: Context) -> MKMapView {

        let mapView = MKMapView()

        mapView.delegate = context.coordinator

        mapView.mapType = .standard

        mapView.isPitchEnabled = false
        mapView.isRotateEnabled = false

        mapView.showsCompass = false
        mapView.showsScale = false

        mapView.backgroundColor = UIColor(
            named: "WaterColor"
        )

        // MARK: - Atlas Tiles

        let resourceURL = Bundle.main.resourceURL!

        let possibleLocations = [
            resourceURL.appendingPathComponent("AtlasTiles"),
            resourceURL.appendingPathComponent("Assets/AtlasTiles")
        ]

        if let rootURL = possibleLocations.first(where: { url in

            FileManager.default.fileExists(
                atPath: url
                    .appendingPathComponent("0/0/0.png")
                    .path
            )

        }) {

            let overlay = AtlasTileOverlay(
                rootURL: rootURL
            )

            overlay.canReplaceMapContent = true

            mapView.addOverlay(
                overlay,
                level: .aboveLabels
            )

            print("Atlas tiles loaded successfully")
            print("Atlas path: \(rootURL.path)")

        } else {

            print("ERROR: AtlasTiles not found")

            print(
                "Bundle contents:",
                (try? FileManager.default.contentsOfDirectory(
                    atPath: resourceURL.path
                )) ?? []
            )
        }

        // MARK: - Camera

        let region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: 52,
                longitude: 19
            ),
            span: MKCoordinateSpan(
                latitudeDelta: 35,
                longitudeDelta: 45
            )
        )

        mapView.setRegion(
            region,
            animated: false
        )

        mapView.setCameraZoomRange(
            MKMapView.CameraZoomRange(
                minCenterCoordinateDistance: 1_500_000
            ),
            animated: false
        )

        // MARK: - Country Catalog

        do {

            context.coordinator.catalog =
                try CountryCatalog.load()

        } catch {

            print("Country catalog error: \(error)")
        }

        // MARK: - Initial Highlights

        context.coordinator.updateHighlights(
            highlightedCountryCodes,
            on: mapView
        )

        print("MKMapView created")

        return mapView
    }

    // MARK: - Update Map

    func updateUIView(
        _ uiView: MKMapView,
        context: Context
    ) {

        context.coordinator.updateHighlights(
            highlightedCountryCodes,
            on: uiView
        )
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, MKMapViewDelegate {

        var catalog: CountryCatalog?

        private var activeHighlights: [String: [MKOverlay]] = [:]

        // MARK: - Update Highlights

        func updateHighlights(
            _ countryCodes: Set<String>,
            on mapView: MKMapView
        ) {

            guard let catalog else {
                return
            }

            let currentCodes = Set(activeHighlights.keys)

            let codesToRemove = currentCodes
                .subtracting(countryCodes)

            let codesToAdd = countryCodes
                .subtracting(currentCodes)

            guard !codesToRemove.isEmpty
                    || !codesToAdd.isEmpty
            else {
                return
            }

            // Remove outdated highlights

            for code in codesToRemove {

                if let overlays = activeHighlights
                    .removeValue(forKey: code) {

                    mapView.removeOverlays(overlays)
                }
            }

            // Add new highlights

            for code in codesToAdd.sorted() {

                let overlays = catalog
                    .geometries(for: code)
                    .flatMap(\.overlays)

                guard !overlays.isEmpty else {
                    continue
                }

                activeHighlights[code] = overlays

                mapView.addOverlays(
                    overlays,
                    level: .aboveLabels
                )
            }

            print(
                "Highlighted countries:",
                activeHighlights.keys.sorted()
            )
        }

        // MARK: - Overlay Renderer

        func mapView(
            _ mapView: MKMapView,
            rendererFor overlay: MKOverlay
        ) -> MKOverlayRenderer {

            if let atlasOverlay = overlay as? AtlasTileOverlay {

                return AtlasTileRenderer(
                    tileOverlay: atlasOverlay
                )
            }

            if let tileOverlay = overlay as? MKTileOverlay {

                return MKTileOverlayRenderer(
                    tileOverlay: tileOverlay
                )
            }

            if let polygon = overlay as? MKPolygon {

                let renderer = MKPolygonRenderer(
                    polygon: polygon
                )

                configureCountryRenderer(renderer)

                return renderer
            }

            if let multiPolygon = overlay as? MKMultiPolygon {

                let renderer = MKMultiPolygonRenderer(
                    multiPolygon: multiPolygon
                )

                configureCountryRenderer(renderer)

                return renderer
            }

            return MKOverlayRenderer(
                overlay: overlay
            )
        }

        // MARK: - Country Style

        private func configureCountryRenderer(
            _ renderer: MKOverlayPathRenderer
        ) {

            renderer.fillColor = UIColor(
                named: "HighlightedLandColor"
            ) ?? .systemGreen

            renderer.strokeColor = UIColor(
                named: "MapBorderColor"
            ) ?? .gray

            renderer.lineWidth = 1.2
        }
    }
}
