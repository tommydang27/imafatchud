import UIKit
import UniformTypeIdentifiers
import PhotosUI

final class ShareViewController: UIViewController {

    // MARK: - State
    private var sharedURL: URL?
    private var selectedThumbnail: UIImage?

    // MARK: - UI
    private let urlLabel = UILabel()
    private let captionField = UITextField()
    private let featuredSwitch = UISwitch()
    private let statusLabel = UILabel()

    private let thumbnailImageView = UIImageView()
    private let chooseThumbButton = UIButton(type: .system)

    private let cancelButton = UIButton(type: .system)
    private let publishButton = UIButton(type: .system)

    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        setupUI()
        handleShare()
    }

    // MARK: - UI Setup
    private func setupUI() {
        let titleLabel = UILabel()
        titleLabel.text = "Share to FBLA"
        titleLabel.font = .boldSystemFont(ofSize: 20)

        let helperLabel = UILabel()
        helperLabel.text = "Choose a thumbnail (optional), add a caption, then publish to the FBLA app feed."
        helperLabel.font = .systemFont(ofSize: 12)
        helperLabel.textColor = .secondaryLabel
        helperLabel.numberOfLines = 0

        cancelButton.setTitle("Cancel", for: .normal)
        cancelButton.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)

        publishButton.setTitle("Publish", for: .normal)
        publishButton.titleLabel?.font = .boldSystemFont(ofSize: 17)
        publishButton.addTarget(self, action: #selector(publishTapped), for: .touchUpInside)

        let buttonRow = UIStackView(arrangedSubviews: [cancelButton, UIView(), publishButton])
        buttonRow.axis = .horizontal
        buttonRow.alignment = .center

        // Thumbnail card (this is your “background”)
        thumbnailImageView.contentMode = .scaleAspectFill
        thumbnailImageView.clipsToBounds = true
        thumbnailImageView.layer.cornerRadius = 14
        thumbnailImageView.backgroundColor = .secondarySystemBackground
        thumbnailImageView.translatesAutoresizingMaskIntoConstraints = false
        thumbnailImageView.heightAnchor.constraint(equalToConstant: 160).isActive = true

        // initial placeholder
        applyFallbackThumbnail(domainText: "Loading…", systemIcon: "link")

        chooseThumbButton.setTitle("Choose Thumbnail", for: .normal)
        chooseThumbButton.addTarget(self, action: #selector(chooseThumbnailTapped), for: .touchUpInside)

        urlLabel.numberOfLines = 2
        urlLabel.font = .systemFont(ofSize: 12)
        urlLabel.textColor = .secondaryLabel
        urlLabel.text = "Loading link…"

        captionField.placeholder = "Add a caption (optional)"
        captionField.borderStyle = .roundedRect
        captionField.clearButtonMode = .whileEditing
        captionField.autocapitalizationType = .sentences

        let featuredLabel = UILabel()
        featuredLabel.text = "Pin to top"
        featuredLabel.font = .systemFont(ofSize: 15)

        let featuredRow = UIStackView(arrangedSubviews: [featuredLabel, featuredSwitch])
        featuredRow.axis = .horizontal
        featuredRow.alignment = .center
        featuredRow.distribution = .equalSpacing

        statusLabel.numberOfLines = 0
        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.textColor = .secondaryLabel

        let stack = UIStackView(arrangedSubviews: [
            buttonRow,
            titleLabel,
            helperLabel,
            thumbnailImageView,
            chooseThumbButton,
            urlLabel,
            captionField,
            featuredRow,
            statusLabel
        ])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16)
        ])
    }

    // MARK: - Share Handling
    private func handleShare() {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else {
            statusLabel.text = "Could not read shared content."
            return
        }

        // 1) Try URL
        for item in items {
            for provider in item.attachments ?? [] {
                if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                    provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { [weak self] data, _ in
                        guard let self else { return }
                        if let url = data as? URL {
                            self.setSharedURL(url)
                        } else {
                            DispatchQueue.main.async {
                                self.urlLabel.text = "No link found."
                                self.statusLabel.text = "No link found."
                                self.applyFallbackThumbnail(domainText: "No link", systemIcon: "exclamationmark.triangle")
                            }
                        }
                    }
                    return
                }
            }
        }

        // 2) Fallback: plain text might contain a link
        for item in items {
            for provider in item.attachments ?? [] {
                if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                    provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { [weak self] data, _ in
                        guard let self else { return }
                        if let text = data as? String,
                           let urlString = self.firstURL(in: text),
                           let url = URL(string: urlString) {
                            self.setSharedURL(url)
                        } else {
                            DispatchQueue.main.async {
                                self.urlLabel.text = "No link found."
                                self.statusLabel.text = "No link found."
                                self.applyFallbackThumbnail(domainText: "No link", systemIcon: "exclamationmark.triangle")
                            }
                        }
                    }
                    return
                }
            }
        }

        DispatchQueue.main.async {
            self.urlLabel.text = "No shareable link found."
            self.statusLabel.text = "No shareable link found."
            self.applyFallbackThumbnail(domainText: "No link", systemIcon: "exclamationmark.triangle")
        }
    }

    private func setSharedURL(_ url: URL) {
        sharedURL = url

        DispatchQueue.main.async {
            self.urlLabel.text = url.absoluteString
            self.statusLabel.text = ""

            // Only apply fallback if user hasn't chosen a thumbnail
            if self.selectedThumbnail == nil {
                let domain = url.host ?? "link"
                let icon = self.systemIconName(for: domain)
                self.applyFallbackThumbnail(domainText: domain, systemIcon: icon)
            }
        }
    }

    // MARK: - Thumbnail Picking
    @objc private func chooseThumbnailTapped() {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .images
        config.selectionLimit = 1

        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }

    // MARK: - Helpers
    private func firstURL(in text: String) -> String? {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let match = detector?.firstMatch(in: text, options: [], range: range)
        return match?.url?.absoluteString
    }

    private func systemIconName(for domain: String) -> String {
        let d = domain.lowercased()
        if d.contains("instagram") { return "camera" }
        if d.contains("youtube") || d.contains("youtu.be") { return "play.rectangle" }
        if d.contains("tiktok") { return "music.note" }
        if d.contains("x.com") || d.contains("twitter") { return "bubble.left.and.bubble.right" }
        return "link"
    }

    // Generates a simple “card” image: icon + domain text on a neutral background
    private func applyFallbackThumbnail(domainText: String, systemIcon: String) {
        let size = CGSize(width: 1200, height: 700) // high-res so it looks crisp
        let renderer = UIGraphicsImageRenderer(size: size)

        let image = renderer.image { ctx in
            let rect = CGRect(origin: .zero, size: size)

            // Background
            UIColor.secondarySystemBackground.setFill()
            ctx.fill(rect)

            // Slight border
            UIColor.separator.withAlphaComponent(0.4).setStroke()
            ctx.cgContext.setLineWidth(6)
            ctx.cgContext.stroke(rect.insetBy(dx: 10, dy: 10))

            // Icon
            let iconConfig = UIImage.SymbolConfiguration(pointSize: 120, weight: .semibold)
            let icon = UIImage(systemName: systemIcon, withConfiguration: iconConfig)?
                .withTintColor(.secondaryLabel, renderingMode: .alwaysOriginal)

            if let icon {
                let iconRect = CGRect(x: 70, y: 80, width: 140, height: 140)
                icon.draw(in: iconRect)
            }

            // Text
            let text = domainText
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineBreakMode = .byTruncatingMiddle

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 64, weight: .semibold),
                .foregroundColor: UIColor.label,
                .paragraphStyle: paragraph
            ]

            let textRect = CGRect(x: 70, y: 260, width: size.width - 140, height: 120)
            (text as NSString).draw(in: textRect, withAttributes: attrs)

            // Small hint line
            let hintAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 34, weight: .regular),
                .foregroundColor: UIColor.secondaryLabel
            ]
            ("Tap Publish to add to feed" as NSString).draw(
                in: CGRect(x: 70, y: 360, width: size.width - 140, height: 70),
                withAttributes: hintAttrs
            )
        }

        thumbnailImageView.image = image
    }

    // MARK: - Actions
    @objc private func publishTapped() {
        guard let url = sharedURL else {
            statusLabel.text = "No link to publish."
            return
        }

        let trimmed = captionField.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        let caption = (trimmed?.isEmpty == false) ? trimmed : nil

        // If they chose a thumbnail, save it; otherwise save nil and the app can fall back.
        let thumbnailFilename = selectedThumbnail.flatMap { SharedPostStore.saveThumbnailImage($0) }

        let post = SharedPost(
            url: url.absoluteString,
            isFeatured: featuredSwitch.isOn,
            caption: caption,
            thumbnailFilename: thumbnailFilename
        )

        SharedPostStore.prepend(post)
        complete()
    }

    @objc private func cancelTapped() {
        extensionContext?.cancelRequest(withError: NSError(domain: "user_cancelled", code: 0))
    }

    private func complete() {
        DispatchQueue.main.async {
            self.extensionContext?.completeRequest(returningItems: nil)
        }
    }
}

// MARK: - PHPicker Delegate
extension ShareViewController: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)

        guard let provider = results.first?.itemProvider,
              provider.canLoadObject(ofClass: UIImage.self) else { return }

        provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
            guard let self, let image = object as? UIImage else { return }
            self.selectedThumbnail = image
            DispatchQueue.main.async {
                self.thumbnailImageView.image = image
            }
        }
    }
}
