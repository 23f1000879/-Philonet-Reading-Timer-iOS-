import SwiftUI

public struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @State private var inputUrl = ""
    @State private var inputTitle = ""
    @State private var showValidationError = false
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            List {
                // Section to quickly insert a URL for manual validation
                Section(header: Text("Add Article Manually")) {
                    VStack(alignment: .leading, spacing: 10) {
                        TextField("Article Title", text: $inputTitle)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .disableAutocorrection(true)
                        
                        TextField("URL (e.g. https://example.com)", text: $inputUrl)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.URL)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                        
                        if showValidationError {
                            Text("Please enter a valid URL (starting with http:// or https://) and a title.")
                                .font(.caption2)
                                .foregroundColor(.red)
                        }
                        
                        Button(action: handleAddArticle) {
                            HStack {
                                Spacer()
                                Image(systemName: "plus.circle.fill")
                                    .font(.body)
                                Text("Add to List")
                                    .fontWeight(.bold)
                                Spacer()
                            }
                            .foregroundColor(.white)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .cornerRadius(8)
                        }
                    }
                    .padding(.vertical, 6)
                }
                
                // Section rendering list of saved articles
                Section(header: Text("Saved Reading List")) {
                    if viewModel.articles.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "book.closed")
                                .font(.system(size: 44))
                                .foregroundColor(.secondary.opacity(0.6))
                            Text("Your reading list is empty")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            Text("Open Safari, click Share, and choose 'Philonet Reading Timer' or add a link manually above.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 16)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 36)
                    } else {
                        ForEach(viewModel.articles) { article in
                            NavigationLink(destination: ArticleReaderView(article: article)) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(article.title)
                                        .font(.headline)
                                        .lineLimit(2)
                                        .foregroundColor(.primary)
                                    
                                    HStack {
                                        Text(article.domain)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .lineLimit(1)
                                        
                                        Spacer()
                                        
                                        Text(formattedDate(article.dateAdded))
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    HStack(spacing: 4) {
                                        Image(systemName: "timer")
                                            .font(.caption)
                                            .foregroundColor(.blue)
                                        
                                        Text(article.formattedReadingTime)
                                            .font(.system(.caption, design: .monospaced))
                                            .fontWeight(.bold)
                                            .foregroundColor(.blue)
                                        
                                        Text("read")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(.top, 2)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        .onDelete(perform: viewModel.deleteArticle)
                    }
                }
            }
            .listStyle(InsetGroupedListStyle())
            .navigationTitle("Reading Timer")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationLink(destination: DebugPanelView()) {
                        HStack(spacing: 4) {
                            Image(systemName: "ladybug.fill")
                            Text("Debug Panel")
                                .fontWeight(.medium)
                        }
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !viewModel.articles.isEmpty {
                        Button(action: {
                            viewModel.clearAllArticles()
                        }) {
                            Text("Clear All")
                                .font(.subheadline)
                                .foregroundColor(.red)
                        }
                    }
                }
            }
            .onAppear {
                viewModel.loadArticles()
            }
        }
    }
    
    private func handleAddArticle() {
        let trimmedTitle = inputTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedUrl = inputUrl.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedTitle.isEmpty,
              let url = URL(string: trimmedUrl),
              url.scheme == "http" || url.scheme == "https" else {
            showValidationError = true
            return
        }
        
        showValidationError = false
        viewModel.addArticle(url: url, title: trimmedTitle)
        
        // Reset Inputs
        inputUrl = ""
        inputTitle = ""
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}
