import Fixtures
import Foundation

let usage = """
usage: serevon-fixtures audio --out <dir>
       serevon-fixtures library --count <n> --seed <s> --out <dir> [--files]

"""
func fail(_ message: String, code: Int32) -> Never {
    FileHandle.standardError.write(Data(message.utf8))
    exit(code)
}

let args = Array(CommandLine.arguments.dropFirst())
do {
    switch args.first {
    case "audio" where args.count == 3 && args[1] == "--out":
        for f in try buildCorpus(at: URL(fileURLWithPath: args[2], isDirectory: true)) { print(f.url.path) }
    case "library":
        var count: Int?, seed: UInt64?, out: String?, files = false
        var rest = args.dropFirst()[...]
        while let flag = rest.popFirst() {
            switch flag {
            case "--files": files = true
            case "--count": count = rest.popFirst().flatMap { Int($0) }
            case "--seed": seed = rest.popFirst().flatMap { UInt64($0) }
            case "--out": out = rest.popFirst()
            default: fail(usage, code: 2)
            }
        }
        guard let count, count > 0, let seed, let out else { fail(usage, code: 2) }
        let dir = URL(fileURLWithPath: out, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let tracks = syntheticLibrary(count: count, seed: seed)
        try writeLibraryJSON(tracks, to: dir.appendingPathComponent("library.json"))
        if files { try materialize(tracks, at: dir.appendingPathComponent("files", isDirectory: true)) }
    default:
        fail(usage, code: 2)
    }
} catch {
    fail("serevon-fixtures: \(error)\n", code: 1)
}
