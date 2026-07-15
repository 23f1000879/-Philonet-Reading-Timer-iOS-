import UIKit
import MobileCoreServices

public class ShareViewController: UIViewController {
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        saveSharedURL()
    }
    
    private func saveSharedURL() {
        guard let extensionContext = extensionContext,
              let inputItems = extensionContext.inputItems as? [NSExtensionItem] else {
            self.cancelRequest()
            return
        }
        
        var title: String? = nil
        
        // Inspect title from metadata
        for item in inputItems {
            if let attributedTitle = item.attributedTitle {
                title = attributedTitle.string
            } else if let titleText = item.title {
                title = titleText
            }
        }
        
        let urlType = kUTTypeURL as String
        
        for item in inputItems {
            guard let attachments = item.attachments else { continue }
            
            for provider in attachments {
                if provider.hasItemConformingToTypeIdentifier(urlType) {
                    provider.loadItem(forTypeIdentifier: urlType, options: nil) { [weak self] (urlData, error) in
                        guard let self = self else { return }
                        
                        if let url = urlData as? URL {
                            self.saveAndFinish(url: url, title: title)
                        } else {
                            self.cancelRequest()
                        }
                    }
                    return // Terminate search once URL extraction begins
                }
            }
        }
        
        self.cancelRequest()
    }
    
    private func saveAndFinish(url: URL, title: String?) {
        // Fallback to domain if title is nil or empty
        let finalTitle = (title?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false) ? title! : (url.host ?? "Shared Webpage")
        
        // Save using the shared App Group persistence suite
        let persistence = PersistenceManager(suiteName: "group.com.philonet.ReadingTimer")
        persistence.addArticle(url: url, title: finalTitle)
        
        // Notify iOS extension context we are complete
        self.extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
    }
    
    private func cancelRequest() {
        self.extensionContext?.cancelRequest(
            withError: NSError(
                domain: "com.philonet.ReadingTimer",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Failed to extract shared URL"]
            )
        )
    }
}
