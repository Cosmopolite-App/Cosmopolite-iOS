import SwiftUI

struct MapModePicker: View {

    @Binding var selection: MapMode

    var body: some View {

        Picker("Map mode", selection: $selection) {

            ForEach(MapMode.allCases) { mode in

                Text(mode.title)
                    .tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Map mode")
    }
}

// MARK: - Preview

#Preview {

    @Previewable @State var selection: MapMode = .been

    MapModePicker(selection: $selection)
        .padding(24)
        .background(Color("WaterColor"))
}
