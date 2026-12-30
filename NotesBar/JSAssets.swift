import WebKit

/// Serve only packaged preview assets. Never resolve arbitrary paths from note content.
final class JSAssets: NSObject, WKURLSchemeHandler {
    private static let types = [
        "mermaid": "application/javascript", "katex": "application/javascript",
        "auto-render": "application/javascript", "katex-style": "text/css"
    ]

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, url.host == "assets",
              let type = Self.types[url.lastPathComponent],
              let file = Bundle.main.url(forResource: url.lastPathComponent, withExtension: "txt"),
              let data = try? Data(contentsOf: file, options: .mappedIfSafe) else {
            task.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        task.didReceive(URLResponse(url: url, mimeType: type, expectedContentLength: data.count, textEncodingName: "utf-8"))
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
