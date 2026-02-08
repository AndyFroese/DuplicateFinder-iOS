//
//  ViewController.swift
//  DuplicateFinder
//
//  Created by Claude Code
//

import UIKit
import WebKit
import Photos
import CommonCrypto

class ViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate {

    var webView: WKWebView!

    override func viewDidLoad() {
        super.viewDidLoad()

        setupWebView()
        checkPhotoPermissions()
    }

    func setupWebView() {
        let config = WKWebViewConfiguration()
        let contentController = WKUserContentController()

        contentController.add(self, name: "iOS")
        config.userContentController = contentController

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.navigationDelegate = self
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(webView)

        if let htmlPath = Bundle.main.path(forResource: "index", ofType: "html") {
            let url = URL(fileURLWithPath: htmlPath)
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
    }

    func checkPhotoPermissions() {
        let status = PHPhotoLibrary.authorizationStatus()
        if status == .notDetermined {
            PHPhotoLibrary.requestAuthorization { newStatus in
                if newStatus != .authorized {
                    DispatchQueue.main.async {
                        self.showPermissionAlert()
                    }
                }
            }
        } else if status != .authorized {
            showPermissionAlert()
        }
    }

    func showPermissionAlert() {
        let alert = UIAlertController(
            title: "Berechtigung erforderlich",
            message: "Diese App benötigt Zugriff auf Ihre Fotos, um Duplikate zu finden.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Einstellungen", style: .default) { _ in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        })
        alert.addAction(UIAlertAction(title: "Abbrechen", style: .cancel))
        present(alert, animated: true)
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let action = body["action"] as? String else { return }

        switch action {
        case "getStoragePaths":
            handleGetStoragePaths()
        case "scanForDuplicates":
            handleScanForDuplicates(body: body)
        case "deleteFile":
            handleDeleteFile(body: body)
        default:
            break
        }
    }

    func handleGetStoragePaths() {
        let paths = ["Photos"]
        sendToJS(action: "storagePaths", data: paths)
    }

    func handleScanForDuplicates(body: [String: Any]) {
        guard let searchImages = body["searchImages"] as? Bool,
              let searchVideos = body["searchVideos"] as? Bool else { return }

        DispatchQueue.global(qos: .userInitiated).async {
            let result = self.scanPhotosLibrary(searchImages: searchImages, searchVideos: searchVideos)
            DispatchQueue.main.async {
                self.sendToJS(action: "scanResults", data: result)
            }
        }
    }

    func scanPhotosLibrary(searchImages: Bool, searchVideos: Bool) -> [String: Any] {
        var filesByHash: [String: [[String: Any]]] = [:]
        var totalFiles = 0

        let fetchOptions = PHFetchOptions()
        var mediaTypes: [PHAssetMediaType] = []
        if searchImages { mediaTypes.append(.image) }
        if searchVideos { mediaTypes.append(.video) }

        fetchOptions.predicate = NSPredicate(format: "mediaType IN %@", mediaTypes.map { $0.rawValue })

        let assets = PHAsset.fetchAssets(with: fetchOptions)
        let semaphore = DispatchSemaphore(value: 0)

        assets.enumerateObjects { asset, _, _ in
            totalFiles += 1

            let resources = PHAssetResource.assetResources(for: asset)
            guard let resource = resources.first else { return }

            let manager = PHImageManager.default()
            let options = PHImageRequestOptions()
            options.isSynchronous = true
            options.deliveryMode = .highQualityFormat

            if asset.mediaType == .image {
                manager.requestImageDataAndOrientation(for: asset, options: options) { data, _, _, _ in
                    guard let imageData = data else {
                        semaphore.signal()
                        return
                    }

                    let hash = self.md5Hash(data: imageData)
                    let fileInfo: [String: Any] = [
                        "path": asset.localIdentifier,
                        "name": resource.originalFilename,
                        "size": imageData.count,
                        "sizeFormatted": self.formatFileSize(bytes: Int64(imageData.count)),
                        "modified": Int(asset.creationDate?.timeIntervalSince1970 ?? 0) * 1000,
                        "modifiedFormatted": self.formatDate(date: asset.creationDate),
                        "isImage": true,
                        "isVideo": false,
                        "asset": asset
                    ]

                    if filesByHash[hash] == nil {
                        filesByHash[hash] = []
                    }
                    filesByHash[hash]?.append(fileInfo)
                    semaphore.signal()
                }
                semaphore.wait()
            } else if asset.mediaType == .video {
                let videoOptions = PHVideoRequestOptions()
                videoOptions.deliveryMode = .highQualityFormat

                manager.requestAVAsset(forVideo: asset, options: videoOptions) { avAsset, _, _ in
                    guard let urlAsset = avAsset as? AVURLAsset else {
                        semaphore.signal()
                        return
                    }

                    do {
                        let data = try Data(contentsOf: urlAsset.url)
                        let hash = self.md5Hash(data: data)

                        let fileInfo: [String: Any] = [
                            "path": asset.localIdentifier,
                            "name": resource.originalFilename,
                            "size": data.count,
                            "sizeFormatted": self.formatFileSize(bytes: Int64(data.count)),
                            "modified": Int(asset.creationDate?.timeIntervalSince1970 ?? 0) * 1000,
                            "modifiedFormatted": self.formatDate(date: asset.creationDate),
                            "isImage": false,
                            "isVideo": true,
                            "asset": asset
                        ]

                        if filesByHash[hash] == nil {
                            filesByHash[hash] = []
                        }
                        filesByHash[hash]?.append(fileInfo)
                    } catch {
                        print("Error reading video: \(error)")
                    }
                    semaphore.signal()
                }
                semaphore.wait()
            }
        }

        var groups: [[String: Any]] = []
        for (_, files) in filesByHash where files.count > 1 {
            // Remove asset objects before sending to JS
            let cleanFiles = files.map { fileInfo -> [String: Any] in
                var cleanInfo = fileInfo
                cleanInfo.removeValue(forKey: "asset")
                return cleanInfo
            }

            groups.append([
                "type": "hash",
                "label": "Identischer Inhalt",
                "files": cleanFiles
            ])
        }

        return [
            "groups": groups,
            "totalFiles": totalFiles
        ]
    }

    func handleDeleteFile(body: [String: Any]) {
        guard let path = body["path"] as? String else { return }

        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [path], options: nil)
        guard let asset = fetchResult.firstObject else {
            sendToJS(action: "deleteResult", data: ["success": false])
            return
        }

        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets([asset] as NSArray)
        }) { success, error in
            DispatchQueue.main.async {
                self.sendToJS(action: "deleteResult", data: ["success": success])
            }
        }
    }

    // MARK: - Helper Methods

    func md5Hash(data: Data) -> String {
        var digest = [UInt8](repeating: 0, count: Int(CC_MD5_DIGEST_LENGTH))
        data.withUnsafeBytes { bytes in
            _ = CC_MD5(bytes.baseAddress, CC_LONG(data.count), &digest)
        }
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    func formatFileSize(bytes: Int64) -> String {
        let kb = Double(bytes) / 1024.0
        let mb = kb / 1024.0
        let gb = mb / 1024.0

        if gb >= 1.0 {
            return String(format: "%.1f GB", gb)
        } else if mb >= 1.0 {
            return String(format: "%.1f MB", mb)
        } else if kb >= 1.0 {
            return String(format: "%.1f KB", kb)
        } else {
            return "\(bytes) B"
        }
    }

    func formatDate(date: Date?) -> String {
        guard let date = date else { return "" }
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy HH:mm"
        formatter.locale = Locale(identifier: "de_DE")
        return formatter.string(from: date)
    }

    func sendToJS(action: String, data: Any) {
        guard let jsonData = try? JSONSerialization.data(withJSONObject: data),
              let jsonString = String(data: jsonData, encoding: .utf8) else { return }

        let escapedString = jsonString.replacingOccurrences(of: "\\", with: "\\\\")
                                      .replacingOccurrences(of: "'", with: "\\'")
                                      .replacingOccurrences(of: "\n", with: "\\n")
                                      .replacingOccurrences(of: "\r", with: "\\r")

        let js = "window.handleiOSMessage('\(action)', '\(escapedString)');"
        webView.evaluateJavaScript(js)
    }
}
