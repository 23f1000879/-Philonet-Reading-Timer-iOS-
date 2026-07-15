import SwiftUI

public struct ArticleReaderView: View {
    @StateObject private var viewModel: ArticleReaderViewModel
    @Environment(\.presentationMode) var presentationMode
    @Environment(\.scenePhase) private var scenePhase
    
    public init(article: Article) {
        _viewModel = StateObject(wrappedValue: ArticleReaderViewModel(article: article))
    }
    
    public var body: some View {
        ZStack(alignment: .bottom) {
            WebView(url: viewModel.article.url)
                .edgesIgnoringSafeArea(.bottom)
            
            // Beautiful floating timer badge
            HStack(spacing: 8) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 8, height: 8)
                
                Text("Reading Time: \(viewModel.formattedReadingTime)")
                    .font(.system(.footnote, design: .monospaced))
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(Color.black.opacity(0.85))
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.3), radius: 8, x: 0, y: 4)
            )
            .padding(.bottom, 24)
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle(viewModel.article.title)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(destination: DebugPanelView()) {
                    Image(systemName: "ladybug.fill")
                        .foregroundColor(.accentColor)
                }
            }
        }
        .onAppear {
            viewModel.startReading()
        }
        .onDisappear {
            viewModel.stopReading()
        }
        .onChange(of: scenePhase) { newPhase in
            switch newPhase {
            case .active:
                viewModel.setVisibility(true)
            case .inactive, .background:
                viewModel.setVisibility(false)
            @unknown default:
                break
            }
        }
    }
}
