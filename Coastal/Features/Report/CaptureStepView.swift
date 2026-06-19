import SwiftUI
import PhotosUI
import UIKit
import CoastalCore

struct CaptureStepView: View {
    @Bindable var model: ReportFlowViewModel
    @Bindable var location: LocationProvider

    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var showCamera = false

    var body: some View {
        Form {
            Section("Photos") {
                if !model.capturedPhotos.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(Array(model.capturedPhotos.enumerated()), id: \.offset) { _, data in
                                if let ui = UIImage(data: data) {
                                    Image(uiImage: ui).resizable().scaledToFill()
                                        .frame(width: 80, height: 80)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                    }
                }
                PhotosPicker(selection: $pickerItems, maxSelectionCount: 4, matching: .images) {
                    Label("Add from library", systemImage: "photo.on.rectangle")
                }
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button {
                        showCamera = true
                    } label: { Label("Take photo", systemImage: "camera.fill") }
                }
            }

            Section("Why are you reporting?") {
                TextField("Describe what you see", text: $model.notes, axis: .vertical)
                    .lineLimit(3...6)
            }

            Section("Location") {
                if let lat = model.latitude, let lon = model.longitude {
                    Label(String(format: "%.4f, %.4f", lat, lon), systemImage: "mappin.circle.fill")
                        .foregroundStyle(Theme.oceanTeal)
                }
                Button {
                    location.requestWhenInUse()
                    location.requestLocation()
                } label: { Label("Use my location", systemImage: "location.fill") }

                TextField("Or enter lat, lon (e.g. 25.71, -80.16)", text: $model.manualLocationText)
                    .keyboardType(.numbersAndPunctuation)
                    .onSubmit { model.applyManualLocation() }
                Button("Apply entered coordinates") { model.applyManualLocation() }
                    .disabled(CoordinateParsing.parse(model.manualLocationText) == nil)
            }
        }
        .onChange(of: pickerItems) { _, items in
            Task {
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        model.capturedPhotos.append(data)
                    }
                }
                pickerItems = []
            }
        }
        .onChange(of: location.coordinate?.latitude) { _, _ in
            if let c = location.coordinate {
                model.latitude = c.latitude
                model.longitude = c.longitude
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { data in model.capturedPhotos.append(data) }
                .ignoresSafeArea()
        }
    }
}
