import PhotosUI
import SwiftUI

/// Progress photos: any two dates side by side, then every photo. Dates and
/// weights only — no judgement, and nothing leaves the iPhone.
struct ProgressPhotosSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router
    @State private var library = ProgressPhotoLibrary.shared
    @State private var pickedItem: PhotosPickerItem?
    @State private var pending: PendingPhoto?
    @State private var opened: ProgressPhoto?
    @State private var leftID: UUID?
    @State private var rightID: UUID?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if library.photos.isEmpty {
                        empty
                    } else {
                        if library.photos.count > 1 { compare }
                        grid
                    }
                    Label("Photos stay on this iPhone. They aren’t uploaded or backed up, so they won’t move to a new iPhone. Turn on App Lock in Privacy to keep them behind Face ID or your passcode.", systemImage: "lock.fill")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.ColorToken.secondaryText)
                        .padding(.horizontal, 16)
                }
                .padding(.horizontal, AppTheme.Spacing.medium)
                .readableWidth()
                .padding(.vertical, 16)
                .animation(.snappy, value: library.photos)
            }
            .background(AppTheme.ColorToken.background.ignoresSafeArea())
            .navigationTitle("Progress photos")
            .navigationBarTitleDisplayMode(.inline)
            .compatNavigationBarBlur()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CompatToolbarRoleButton(role: .close) { dismiss() }
                        .tint(AppTheme.ColorToken.primaryText)
                }
                if !library.photos.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        PhotosPicker(selection: $pickedItem, matching: .images) {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("Add photo")
                    }
                }
            }
        }
        .onAppear { library.load() }
        .onChange(of: pickedItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let preview = UIImage(data: data) {
                    pending = PendingPhoto(data: data, preview: preview)
                } else {
                    router.show(.error(String(localized: "Couldn’t open that photo")))
                }
                pickedItem = nil
            }
        }
        .sheet(item: $pending) { AddProgressPhotoSheet(photo: $0) }
        .sheet(item: $opened) { ProgressPhotoViewer(photo: $0) }
    }

    private var empty: some View {
        VStack(spacing: 12) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.largeTitle)
                .foregroundStyle(AppTheme.ColorToken.accent)
                .accessibilityHidden(true)
            Text("See your progress over time")
                .font(.headline)
            Text("Add a photo now and then, and compare any two dates side by side.")
                .font(.subheadline)
                .foregroundStyle(AppTheme.ColorToken.secondaryText)
                .multilineTextAlignment(.center)
            PhotosPicker(selection: $pickedItem, matching: .images) {
                Text("Add photo")
            }
            .buttonStyle(.primary)
            .padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .groupedCard()
    }

    // MARK: Compare

    private var compare: some View {
        let photos = library.photos
        let left = photos.first { $0.id == leftID } ?? photos[0]
        let right = photos.first { $0.id == rightID } ?? photos[photos.count - 1]
        return HStack(alignment: .top, spacing: 12) {
            ComparePane(photo: left) { leftID = $0 }
            ComparePane(photo: right) { rightID = $0 }
        }
        .padding(12)
        .groupedCard()
    }

    private var grid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(library.photos.reversed()) { photo in
                Button { opened = photo } label: {
                    ProgressPhotoImage(photo: photo, maxPixels: 500)
                        .overlay(alignment: .bottomLeading) {
                            Text(photo.day.dayMonth)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.black.opacity(0.55), in: .capsule)
                                .padding(6)
                        }
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Photo from \(photo.day.longWeekdayDayMonth)")
            }
        }
    }
}

/// A photo the user picked, waiting for its date.
private struct PendingPhoto: Identifiable {
    let id = UUID()
    let data: Data
    let preview: UIImage
}

/// One side of the comparison: the photo, its date (tap to change), and
/// the weight logged around then.
private struct ComparePane: View {
    @Environment(MedicineStore.self) private var store
    @State private var library = ProgressPhotoLibrary.shared
    let photo: ProgressPhoto
    let onPick: (UUID) -> Void

    var body: some View {
        VStack(spacing: 8) {
            ProgressPhotoImage(photo: photo, maxPixels: 900)
                .accessibilityLabel("Photo from \(photo.day.longWeekdayDayMonth)")
            Menu {
                ForEach(library.photos.reversed()) { option in
                    Button {
                        HapticFeedback.selection()
                        onPick(option.id)
                    } label: {
                        if option.id == photo.id {
                            Label(Self.date(option.day), systemImage: "checkmark")
                        } else {
                            Text(verbatim: Self.date(option.day))
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(verbatim: Self.date(photo.day))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2.weight(.semibold))
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppTheme.ColorToken.accent)
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            if let weight = nearestWeight {
                Text(verbatim: store.settings.weightUnit.format(weight.kilograms))
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.ColorToken.secondaryText)
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// The weigh-in closest to the photo, within a week of it.
    private var nearestWeight: WeightEntry? {
        store.weights
            .map { (entry: $0, gap: abs(Calendar.current.days(from: $0.day, to: photo.day))) }
            .filter { $0.gap <= 7 }
            .min { $0.gap < $1.gap }?.entry
    }

    private static func date(_ day: Date) -> String {
        day.formatted(.dateTime.locale(AppLanguage.formatLocale).day().month(.abbreviated).year())
    }
}

/// A saved photo, loaded when it comes on screen, cropped to 3:4.
private struct ProgressPhotoImage: View {
    let photo: ProgressPhoto
    let maxPixels: Int
    @State private var image: UIImage?

    var body: some View {
        AppTheme.ColorToken.controlFill
            .aspectRatio(3 / 4, contentMode: .fit)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                }
            }
            .clipShape(.rect(cornerRadius: 14, style: .continuous))
            .task(id: photo.id) {
                let loaded = await ProgressPhotoLibrary.shared.image(for: photo, maxPixels: maxPixels)
                withAnimation(.easeOut(duration: 0.2)) { image = loaded }
            }
    }
}

/// Sets the date before a picked photo is saved.
private struct AddProgressPhotoSheet: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    let photo: PendingPhoto
    @State private var day = Date.now
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Image(uiImage: photo.preview)
                    .resizable()
                    .scaledToFit()
                    .clipShape(.rect(cornerRadius: 18, style: .continuous))
                    .accessibilityHidden(true)
                GroupedSection {
                    DatePicker("Date", selection: $day, in: ...Date.now, displayedComponents: .date)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 52)
                }
            }
            .padding(AppTheme.Spacing.medium)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.ColorToken.background.ignoresSafeArea())
            .navigationTitle("Add photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(isSaving)
                }
            }
        }
    }

    private func save() {
        isSaving = true
        Task {
            if await ProgressPhotoLibrary.shared.add(photo.data, day: day) {
                HapticFeedback.notification(.success)
                dismiss()
            } else {
                isSaving = false
                router.show(.error(String(localized: "Couldn’t save the photo")))
            }
        }
    }
}

/// One photo, whole, with Delete.
private struct ProgressPhotoViewer: View {
    @Environment(\.dismiss) private var dismiss
    let photo: ProgressPhoto
    @State private var image: UIImage?
    @State private var confirmsDelete = false

    var body: some View {
        NavigationStack {
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.ColorToken.background.ignoresSafeArea())
            .navigationTitle(photo.day.formatted(.dateTime.locale(AppLanguage.formatLocale).day().month(.abbreviated).year()))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CompatToolbarRoleButton(role: .close) { dismiss() }
                        .tint(AppTheme.ColorToken.primaryText)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { confirmsDelete = true } label: { Image(systemName: "trash") }
                        .tint(AppTheme.ColorToken.destructive)
                        .accessibilityLabel("Delete")
                }
            }
            .confirmationDialog("Delete this photo?", isPresented: $confirmsDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    ProgressPhotoLibrary.shared.delete(photo)
                    dismiss()
                }
            } message: {
                Text("You can’t undo this.")
            }
        }
        .task { image = await ProgressPhotoLibrary.shared.image(for: photo, maxPixels: 1600) }
    }
}
