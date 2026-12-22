import PhotosUI
import SwiftUI
import UIKit

/// Standalone gallery to inspect Attachments UI without a live Gateway session.
struct AttachmentsPreviewView: View {
    @Environment(\.brand) private var brand
    @State private var samples: [ChatAttachment] = Self.seedSamples
    @State private var photoPicks: [PhotosPickerItem] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                sectionTitle("Composer · inline")
                Attachments(variant: .inline) {
                    ForEach(samples) { item in
                        AttachmentChip(
                            data: item,
                            onRemove: { samples.removeAll { $0.id == item.id } }
                        )
                    }
                }

                PhotosPicker(
                    selection: $photoPicks,
                    maxSelectionCount: 4,
                    matching: .images
                ) {
                    Label("从相册添加", systemImage: "photo.on.rectangle")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(brand.onPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(brand.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .onChange(of: photoPicks) { _, items in
                    Task { await ingest(items) }
                }

                sectionTitle("Message · grid")
                Attachments(variant: .grid) {
                    ForEach(samples) { item in
                        AttachmentGridItem(
                            data: item,
                            onRemove: { samples.removeAll { $0.id == item.id } }
                        )
                    }
                }

                sectionTitle("List")
                Attachments(variant: .list) {
                    ForEach(samples) { item in
                        AttachmentListRow(
                            data: item,
                            onRemove: { samples.removeAll { $0.id == item.id } }
                        )
                    }
                }

                if samples.isEmpty {
                    AttachmentEmpty(message: "没有附件 — 点上方从相册添加")
                }
            }
            .padding(20)
        }
        .background(brand.background)
        .navigationTitle("附件预览")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(brand.background, for: .navigationBar)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(brand.textSecondary)
    }

    private func ingest(_ items: [PhotosPickerItem]) async {
        defer { photoPicks = [] }
        for item in items {
            guard samples.count < ChatAttachmentLimits.maxCount else { break }
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let jpeg = image.jpegData(compressionQuality: 0.82)
            else { continue }
            samples.append(
                .file(filename: "photo.jpg", mediaType: "image/jpeg", localData: jpeg)
            )
        }
    }

    private static var seedSamples: [ChatAttachment] {
        var items: [ChatAttachment] = [
            .file(filename: "notes.pdf", mediaType: "application/pdf"),
            .file(filename: "clip.mp4", mediaType: "video/mp4"),
            .sourceDocument(title: "docs.ai-sdk.dev", filename: "page.html", mediaType: "text/html"),
        ]
        if let img = placeholderJPEG() {
            items.insert(
                .file(filename: "shot.jpg", mediaType: "image/jpeg", localData: img),
                at: 0
            )
        }
        return items
    }

    private static func placeholderJPEG() -> Data? {
        let size = CGSize(width: 240, height: 240)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            UIColor(red: 0.93, green: 0.94, blue: 0.96, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            UIColor(red: 0.35, green: 0.45, blue: 0.65, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 60, y: 60, width: 120, height: 120)).fill()
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 18, weight: .semibold),
                .foregroundColor: UIColor.darkGray,
            ]
            ("Preview" as NSString).draw(at: CGPoint(x: 78, y: 200), withAttributes: attrs)
        }
        return image.jpegData(compressionQuality: 0.85)
    }
}
