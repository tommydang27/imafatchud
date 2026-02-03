//
//  LinkPreviewView.swift
//  FBLA
//
//  Created by Tommy Dang on 2/3/26.
//

import SwiftUI
import LinkPresentation

struct LinkPreviewView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> LPLinkView {
        LPLinkView(url: url)  // auto-fetches metadata
    }

    func updateUIView(_ uiView: LPLinkView, context: Context) {}
}
