//
//  SocialHighlightsView.swift
//  FBLA
//
//  Admin approach (Option 1):
//  - Everyone can view posts.
//  - Only admins can mark posts as OFFICIAL and FEATURED.
//  - Featured section shows ONLY official + featured posts.
//

import SwiftUI
import SafariServices

struct URLItem: Identifiable {
    let id = UUID()
    let url: URL
}

final class SocialFeedVM: ObservableObject {
    @Published var posts: [SharedPost] = []

    func refresh() {
        posts = SharedPostStore.load().sorted { $0.createdAt > $1.createdAt }
    }

    func saveEdits(_ post: SharedPost) {
        SharedPostStore.update(post)
        refresh()
    }

    func delete(_ post: SharedPost) {
        SharedPostStore.delete(post)
        refresh()
    }
}

struct SocialHighlightsView: View {
    @StateObject private var vm = SocialFeedVM()
    @State private var selected: URLItem?

    // “Admin mode” (local prototype)
    @AppStorage("fbla_admin_unlocked") private var isAdminUnlocked: Bool = false
    @State private var showAdminSheet = false

    var body: some View {
        NavigationStack {
            List {
                if !featured.isEmpty {
                    Section {
                        ForEach(featured) { post in
                            row(post)
                        }
                    } header: {
                        Text("Featured")
                            .foregroundStyle(FBLATheme.navy)
                    }
                }

                Section {
                    ForEach(vm.posts) { post in
                        row(post)
                    }
                    .onDelete { idxSet in
                        guard isAdminUnlocked else { return } // only admins can delete
                        for idx in idxSet {
                            vm.delete(vm.posts[idx])
                        }
                    }
                } header: {
                    Text("Recent")
                        .foregroundStyle(FBLATheme.navy)
                }
            }
            .navigationTitle("Social Highlights")
            .tint(FBLATheme.blue)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAdminSheet = true
                    } label: {
                        Image(systemName: isAdminUnlocked ? "lock.open" : "lock")
                    }
                    .accessibilityLabel(isAdminUnlocked ? "Admin unlocked" : "Admin locked")
                }
            }
            .onAppear { vm.refresh() }
            .refreshable { vm.refresh() }
            .sheet(item: $selected) { item in
                SafariView(url: item.url)
            }
            .sheet(isPresented: $showAdminSheet) {
                AdminUnlockView(isAdminUnlocked: $isAdminUnlocked)
                    .presentationDetents([.medium])
            }
        }
    }

    // Featured is ONLY official + featured
    private var featured: [SharedPost] {
        Array(vm.posts
            .filter { $0.isOfficial && $0.isFeatured }
            .sorted { $0.createdAt > $1.createdAt }
            .prefix(5)
        )
    }

    private func row(_ post: SharedPost) -> some View {
        VStack(alignment: .leading, spacing: 10) {

            // Thumbnail (chosen by officers) OR fallback card
            thumbnailCard(post)

            HStack(alignment: .center, spacing: 8) {
                Text(platformName(from: post.url))
                    .font(.headline)
                    .foregroundStyle(FBLATheme.navy)

                if post.isOfficial {
                    Text("OFFICIAL")
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(FBLATheme.yellow)
                        .foregroundStyle(FBLATheme.navy)
                        .clipShape(Capsule())
                }
            }

            if let caption = post.caption, !caption.isEmpty {
                Text(caption)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .lineLimit(3)
            }

            Text(post.url)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Text(post.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .background(FBLATheme.card)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(FBLATheme.blue.opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .contentShape(Rectangle())
        .onTapGesture {
            if let url = URL(string: post.url) {
                selected = URLItem(url: url)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            // Admin-only actions
            if isAdminUnlocked {
                Button {
                    var edited = post
                    edited.isOfficial.toggle()
                    // If they turn official off, also remove it from featured
                    if edited.isOfficial == false { edited.isFeatured = false }
                    vm.saveEdits(edited)
                } label: {
                    Label(post.isOfficial ? "Unofficial" : "Official", systemImage: "checkmark.seal")
                }
                .tint(FBLATheme.blue)

                Button {
                    var edited = post
                    // Only allow pinning if it’s official
                    if edited.isOfficial {
                        edited.isFeatured.toggle()
                        vm.saveEdits(edited)
                    }
                } label: {
                    Label(post.isFeatured ? "Unpin" : "Pin", systemImage: "pin")
                }
                .tint(FBLATheme.yellow)

                Button(role: .destructive) {
                    vm.delete(post)
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
        }
    }

    private func thumbnailCard(_ post: SharedPost) -> some View {
        Group {
            if let name = post.thumbnailFilename,
               let uiImage = SharedPostStore.loadThumbnailImage(filename: name) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [FBLATheme.navy.opacity(0.95), FBLATheme.blue.opacity(0.85)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    VStack(spacing: 10) {
                        Image(systemName: iconName(for: post.url))
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(FBLATheme.yellow)

                        Text(platformName(from: post.url))
                            .font(.headline)
                            .foregroundStyle(.white)

                        Text(URL(string: post.url)?.host ?? post.url)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.85))
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 12)
                }
            }
        }
        .frame(height: 170)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func iconName(for urlString: String) -> String {
        let host = URL(string: urlString)?.host?.lowercased() ?? ""
        if host.contains("instagram") { return "camera" }
        if host.contains("youtube") || host.contains("youtu.be") { return "play.rectangle" }
        if host.contains("tiktok") { return "music.note" }
        if host.contains("x.com") || host.contains("twitter") { return "bubble.left.and.bubble.right" }
        return "link"
    }

    private func platformName(from urlString: String) -> String {
        guard let host = URL(string: urlString)?.host else { return "Shared Link" }
        if host.contains("instagram") { return "Instagram" }
        if host.contains("youtube") || host.contains("youtu.be") { return "YouTube" }
        if host.contains("tiktok") { return "TikTok" }
        if host.contains("x.com") || host.contains("twitter.com") { return "X" }
        return host
    }
}

// MARK: - Admin unlock (local prototype)
struct AdminUnlockView: View {
    @Binding var isAdminUnlocked: Bool
    @Environment(\.dismiss) private var dismiss

    @State private var password = ""
    @State private var message: String?

    // For FBLA prototype: hardcode, or load from a config file.
    // In a real product, this would be server-based auth.
    private let adminPassword = "fbla2026"

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Admin Mode")
                    .font(.title2.bold())
                    .foregroundStyle(FBLATheme.navy)

                Text("Only admins can mark posts as OFFICIAL and pin them to Featured.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                SecureField("Enter admin password", text: $password)
                    .textFieldStyle(.roundedBorder)

                if let message {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                HStack(spacing: 12) {
                    Button("Lock") {
                        isAdminUnlocked = false
                        dismiss()
                    }
                    .buttonStyle(.bordered)

                    Button("Unlock") {
                        if password == adminPassword {
                            isAdminUnlocked = true
                            dismiss()
                        } else {
                            message = "Wrong password."
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(FBLATheme.blue)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Admin")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}
