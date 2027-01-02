import SwiftUI
import WebKit
import CoreAudioKit

/// Trang web Học đàn chạy trong WKWebView. Trang được tải từ GitHub Pages
/// (để tự cập nhật); khi không có mạng thì mở bản kèm trong app.
struct PianoWebView: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> PianoViewController { PianoViewController() }
    func updateUIViewController(_ vc: PianoViewController, context: Context) {}
}

final class PianoViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    static let remote = URL(string: "https://vvietchi.github.io/hoc-dan-piano/")!
    private var web: WKWebView!
    private let midi = MIDIBridge()
    private var usedLocal = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        let ucc = WKUserContentController()
        if let url = Bundle.main.url(forResource: "midi-shim", withExtension: "js", subdirectory: "web"),
           let js = try? String(contentsOf: url, encoding: .utf8) {
            ucc.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        ucc.add(self, name: "midi")
        cfg.userContentController = ucc
        web = WKWebView(frame: view.bounds, configuration: cfg)
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        view.addSubview(web)

        midi.onMessage = { [weak self] id, bytes in
            let arr = bytes.map(String.init).joined(separator: ",")
            self?.web.evaluateJavaScript("window.__hocdanMidi&&window.__hocdanMidi.msg('\(id)',[\(arr)])")
        }
        midi.onChange = { [weak self] in self?.sendPorts() }

        web.load(URLRequest(url: Self.remote, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 12))
    }

    private func sendPorts() {
        let list = midi.sources().map { ["id": $0.id, "name": $0.name, "man": $0.manufacturer] }
        guard let data = try? JSONSerialization.data(withJSONObject: list),
              let json = String(data: data, encoding: .utf8) else { return }
        web.evaluateJavaScript("window.__hocdanMidi&&window.__hocdanMidi.ports(\(json))")
    }

    private func loadLocal() {
        guard !usedLocal, let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "web") else { return }
        usedLocal = true
        var comps = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        comps.query = "rieng"
        web.loadFileURL(comps.url!, allowingReadAccessTo: url.deletingLastPathComponent())
    }

    // MARK: JS -> native
    func userContentController(_ ucc: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else { return }
        switch cmd {
        case "list": sendPorts()
        case "bt": showBluetooth()
        default: break
        }
    }

    private func showBluetooth() {
        let bt = CABTMIDICentralViewController()
        bt.navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(closeBluetooth))
        let nav = UINavigationController(rootViewController: bt)
        nav.modalPresentationStyle = .formSheet
        present(nav, animated: true)
    }
    @objc private func closeBluetooth() { dismiss(animated: true) { [weak self] in self?.sendPorts() } }

    // MARK: navigation
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { loadLocal() }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { loadLocal() }
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        // Liên kết ra ngoài trang thì mở bằng Safari.
        if let url = action.request.url, action.navigationType == .linkActivated,
           url.host != Self.remote.host, url.scheme != "file" {
            UIApplication.shared.open(url); decisionHandler(.cancel); return
        }
        decisionHandler(.allow)
    }

    // Cho phép micro khi trang xin (iOS 15+).
    @available(iOS 15.0, *)
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo,
                 type: WKMediaCaptureType, decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(type == .microphone ? .grant : .prompt)
    }
}
