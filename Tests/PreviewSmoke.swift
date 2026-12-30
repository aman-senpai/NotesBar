import WebKit
import AppKit

@main
final class PreviewSmoke: NSObject, WKNavigationDelegate {
    static var view: WKWebView!
    static let delegate = PreviewSmoke()

    static func main() {
        _ = NSApplication.shared
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(JSAssets(), forURLScheme: "notesbar-preview")
        view = WKWebView(frame: CGRect(x: 0, y: 0, width: 500, height: 320), configuration: config)
        view.navigationDelegate = delegate
        view.loadHTMLString("""
        <!DOCTYPE html>
        <link rel="stylesheet" href="notesbar-preview://assets/katex-style">
        <script src="notesbar-preview://assets/mermaid"></script>
        <script src="notesbar-preview://assets/katex"></script>
        <script src="notesbar-preview://assets/auto-render"></script>
        <body><div id="formula"></div></body>
        """, baseURL: URL(fileURLWithPath: NSTemporaryDirectory()))
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { exit(2) }
        RunLoop.main.run()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        webView.evaluateJavaScript("""
        katex.render("a^2", document.getElementById("formula"));
        typeof mermaid.run === "function" && typeof renderMathInElement === "function"
          && document.querySelector(".katex") !== null && document.styleSheets.length > 0
        """) { result, error in
            if let error { print(error) }
            guard result as? Bool == true else { exit(1) }
            print("Offline preview assets loaded in WebKit")
            exit(0)
        }
    }
}
