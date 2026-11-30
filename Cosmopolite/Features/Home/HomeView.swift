//
//  HomeView.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 09/11/2026.
//

import SwiftUI
import MapKit

struct HomeView: View {
    var body: some View {
        CountriesMapView()
            .ignoresSafeArea()
    }
}

struct CountriesMapView: UIViewRepresentable {

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()

        mapView.delegate = context.coordinator
        let waterOverlay = WaterTileOverlay()
        mapView.addOverlay(waterOverlay, level: .aboveLabels)
        mapView.mapType = .standard

        // Początkowy widok na Europę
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

        mapView.setRegion(region, animated: false)

        // Wczytywanie pliku GeoJSON
        guard let url = Bundle.main.url(
            forResource: "countries",
            withExtension: "geojson"
        ) else {
            print("Nie znaleziono countries.geojson")
            return mapView
        }

        do {
            let data = try Data(contentsOf: url)

            let decoder = MKGeoJSONDecoder()
            let objects = try decoder.decode(data)

            var overlays: [MKOverlay] = []

            for object in objects {

                guard let feature = object as? MKGeoJSONFeature
                else { continue }

                for geometry in feature.geometry {

                    if let polygon = geometry as? MKPolygon {
                        overlays.append(polygon)
                    }

                    if let multiPolygon = geometry as? MKMultiPolygon {
                        overlays.append(multiPolygon)
                    }
                }
            }

            mapView.addOverlays(overlays, level: .aboveLabels)

            print("Wczytano \(overlays.count) obszarów")

        } catch {
            print("Błąd GeoJSON: \(error)")
        }

        return mapView
    }

    func updateUIView(
        _ uiView: MKMapView,
        context: Context
    ) {}

    // Rysowanie granic krajów
    class Coordinator: NSObject, MKMapViewDelegate {

        func mapView(
            _ mapView: MKMapView,
            rendererFor overlay: MKOverlay
        ) -> MKOverlayRenderer {
            
            if let water = overlay as? WaterTileOverlay {
                return MKTileOverlayRenderer(tileOverlay: water)
            }

            let renderer: MKOverlayPathRenderer

            if let polygon = overlay as? MKPolygon {
                renderer = MKPolygonRenderer(polygon: polygon)

            } else if let multiPolygon = overlay as? MKMultiPolygon {
                renderer = MKMultiPolygonRenderer(
                    multiPolygon: multiPolygon
                )

            } else {
                return MKOverlayRenderer(overlay: overlay)
            }

            // Kolor wypełnienia
            renderer.fillColor = UIColor(Color("LandColor"))

            // Kolor granic
            renderer.strokeColor = UIColor(Color("WaterColor"))

            // Grubość granic
            renderer.lineWidth = 2

            return renderer
        }
    }
}


final class WaterTileOverlay: MKTileOverlay {

    private static let tileData: Data = {
        let size = CGSize(width: 256, height: 256)

        let renderer = UIGraphicsImageRenderer(size: size)

        let image = renderer.image { context in
            let color = UIColor(named: "WaterColor")
                ?? .systemBlue

            color.setFill()
            context.fill(
                CGRect(origin: .zero, size: size)
            )
        }

        return image.pngData()!
    }()

    init() {
        super.init(urlTemplate: nil)

        tileSize = CGSize(width: 256, height: 256)
        canReplaceMapContent = true
    }

    override func loadTile(
        at path: MKTileOverlayPath,
        result: @escaping @Sendable (Data?, Error?) -> Void
    ) {
        result(Self.tileData, nil)
    }
}


#Preview {
    HomeView()
}
