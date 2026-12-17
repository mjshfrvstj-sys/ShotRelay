import AppKit
import ImageIO
import UniformTypeIdentifiers

let desktop = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
let board = NSPasteboard.general
let marker = "com.apple.metadata:kMDItemIsScreenCapture"
func capture(_ url: URL) -> Bool {
    var bytes = [UInt8](repeating: 0, count: 256)
    let n = getxattr(url.path, marker, &bytes, bytes.count, 0, XATTR_NOFOLLOW)
    guard n > 0 else { return false }
    return (try? PropertyListSerialization.propertyList(from: Data(bytes.prefix(n)), format: nil)) as? Bool == true
}
struct ID: Hashable {
    let inode: ino_t
    let born: Int
    init(_ s: stat) {
        inode = s.st_ino
        born = s.st_birthtimespec.tv_sec * 1000000000 + s.st_birthtimespec.tv_nsec
    }
}
func info(_ url: URL) -> stat? {
    var s = stat()
    guard lstat(url.path, &s) == 0, s.st_mode & S_IFMT == S_IFREG else { return nil }
    return s
}
func snapshot() throws -> [ID:URL] {
    var result = [ID:URL]()
    for url in try FileManager.default.contentsOfDirectory(at: desktop, includingPropertiesForKeys: [], options: .skipsHiddenFiles) {
        guard ["png","jpg","jpeg","heic","heif","tiff","tif","gif","pdf"].contains(url.pathExtension.lowercased()),
              let s = info(url) else { continue }
        result[ID(s)] = url
    }
    return result
}
func imageItem(_ data: Data) -> NSPasteboardItem? {
    guard let src = CGImageSourceCreateWithData(data as CFData,nil),
          CGImageSourceGetStatus(src) == .statusComplete,
          let image = CGImageSourceCreateImageAtIndex(src,0,[kCGImageSourceShouldCacheImmediately:true] as CFDictionary),
          CGImageSourceGetStatusAtIndex(src,0) == .statusComplete else { return nil }
    let item = NSPasteboardItem()
    if CGImageSourceGetType(src) as String? == UTType.png.identifier {
        item.setData(data,forType:.png)
    } else {
        let rep = NSBitmapImageRep(cgImage:image)
        guard let png = rep.representation(using:.png,properties:[:]) else { return nil }
        item.setData(png,forType:.png)
    }
    return item
}
let fd = open(desktop.path,O_EVTONLY)
guard fd >= 0 else { exit(1) }
let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor:fd,eventMask:[.write,.rename,.delete,.revoke],queue:.main)
var known = try snapshot()
var latest: Int = 0
var observed = board.changeCount
var generation = 0
func clipboardGeneration() -> Int {
    let count = board.changeCount
    if count != observed {
        generation += 1
        observed = count
    }
    return generation
}
func check(_ url: URL, _ id: ID, _ baseline: Int, _ attempt: Int = 0, _ stamp: String = "") {
    guard attempt < 26, id.born > latest, let s = info(url), ID(s) == id else { return }
    guard clipboardGeneration() == baseline else { return }
    let version = "\(s.st_size)-\(s.st_mtimespec)"
    if version == stamp, s.st_size > 0, capture(url),
       let data = try? Data(contentsOf:url), let item = imageItem(data),
       let after = info(url), ID(after) == id, "\(after.st_size)-\(after.st_mtimespec)" == version,
       clipboardGeneration() == baseline {
        board.clearContents()
        if board.writeObjects([item]) { latest = id.born }
        observed = board.changeCount
        return
    }
    DispatchQueue.main.asyncAfter(deadline:.now() + (attempt < 4 ? 0.08 : 0.4)) {
        check(url,id,baseline,attempt+1,version)
    }
}
func scan() {
    let baseline = clipboardGeneration()
    guard let files = try? snapshot() else { exit(1) }
    let now = Date().timeIntervalSince1970
    for id in files.keys.sorted(by: { $0.born > $1.born }) where known[id] == nil && abs(now - Double(id.born)/1e9) < 30 {
        check(files[id]!,id,baseline)
    }
    known = files
}
source.setEventHandler {
    if !source.data.intersection([.rename,.delete,.revoke]).isEmpty { exit(1) }
    scan()
}
source.resume()
scan()
dispatchMain()
