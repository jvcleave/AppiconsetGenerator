//
//  ContentView.swift
//  StoreAssetsBundleGenerator
//
//  Created by jason van cleave on 2/20/26.
//

import SwiftUI

struct ContentView: View {
    @State private var platform: AppIconPlatform = .macOS

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Target Platform")
                .font(.headline)

            Picker("Target Platform", selection: $platform) {
                ForEach(AppIconPlatform.allCases) { target in
                    Text(target.displayName).tag(target)
                }
            }
            .pickerStyle(.segmented)

            IconSelectView(platform: platform)
                .id(platform)
        }
        .padding(16)
    }
}

#Preview {
    ContentView()
}
