//
//  ContentView.swift
//  Example
//
//  Created by sahib hussain on 23/02/26.
//

import SwiftUI
import LinkPreview

struct ContentView: View {
    
    @State private var preview: LinkPreviewMetadata? = nil
    
    var body: some View {
        VStack {
            AsyncImage(url: preview?.imageURL)
                .frame(width: 200, height: 200)
                .clipped()
            Text(preview?.title ?? "")
            Text(preview?.description ?? "")
        }
        .overlay(content: {
            if preview == nil {
                ProgressView()
            }
        })
        .padding()
        .frame(width: 200, height: 300)
        .task {
            await fetchPreview()
        }
    }
    
    private func fetchPreview() async {
        let url = URL(string: "https://github.com/scinfu/SwiftSoup")!
        
        do {
            let result = try await LinkPreview.shared.fetchMetadata(of: url)
            print(result)
            preview = result
        } catch {
            print("Failed to fetch preview: \(error)")
        }
    }
    
}

#Preview {
    ContentView()
}
