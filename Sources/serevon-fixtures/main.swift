import Fixtures
import Foundation

let args = CommandLine.arguments
guard args.count == 4, args[1] == "audio", args[2] == "--out" else {
    FileHandle.standardError.write(Data("usage: serevon-fixtures audio --out <dir>\n".utf8))
    exit(2)
}
do {
    for f in try buildCorpus(at: URL(fileURLWithPath: args[3], isDirectory: true)) { print(f.url.path) }
} catch {
    FileHandle.standardError.write(Data("serevon-fixtures: \(error)\n".utf8))
    exit(1)
}
