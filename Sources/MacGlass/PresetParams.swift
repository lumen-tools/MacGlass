// MacGlass - what librashader's parameter list does not tell: the values a preset sets for its
// parameters (also through #reference) and the order in which its shaders declare them.
// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import LibraBridge

enum PresetParams {
    struct Info {
        /// Parameter values set in the preset (and the presets it references), by parameter name.
        var values: [String: Float] = [:]
        /// Parameter names in the order the shaders declare them (pass order, then `#pragma parameter` order).
        var order: [String] = []
    }

    static func read(_ presetURL: URL) -> Info {
        var entries: [String: String] = [:]
        var shaderPaths: [Int: URL] = [:]
        collect(presetURL, depth: 0, entries: &entries, shaderPaths: &shaderPaths)

        var info = Info()
        for (key, value) in entries {
            if let v = Float(value) { info.values[key] = v }
        }
        let count = Int(entries["shaders"] ?? "") ?? (shaderPaths.keys.max().map { $0 + 1 } ?? 0)
        var seen = Set<String>()
        var visited = Set<String>()
        for i in 0..<count {
            guard let url = shaderPaths[i] else { continue }
            declaredParameters(url, depth: 0, seen: &seen, visited: &visited, order: &info.order)
        }
        return info
    }

    /// librashader lists a parameter once per pass that uses it: keeps the first of each name and sorts
    /// them by declaration order; unknown names keep their order at the end.
    static func ordered<P: MGShaderParameterLike>(_ params: [P], order: [String]) -> [Int] {
        var rank: [String: Int] = [:]
        for (i, n) in order.enumerated() where rank[n] == nil { rank[n] = i }
        var seen = Set<String>()
        let unique = params.indices.filter { seen.insert(params[$0].paramName).inserted }
        return unique.sorted { a, b in
            let ra = rank[params[a].paramName] ?? Int.max, rb = rank[params[b].paramName] ?? Int.max
            return ra != rb ? ra < rb : a < b
        }
    }

    // MARK: - .slangp

    /// Reads `key = value` lines. Referenced presets (`#reference "path"`) are read first, so the
    /// preset's own lines override them, as in RetroArch.
    private static func collect(_ url: URL, depth: Int, entries: inout [String: String], shaderPaths: inout [Int: URL]) {
        guard depth < 16, let text = try? String(contentsOf: url, encoding: .utf8) else { return }
        let dir = url.deletingLastPathComponent()
        var own: [(String, String)] = []
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.lowercased().hasPrefix("#reference") {
                let path = unquote(String(line.dropFirst("#reference".count)).trimmingCharacters(in: .whitespaces))
                if !path.isEmpty {
                    collect(resolve(path, dir), depth: depth + 1,
                            entries: &entries, shaderPaths: &shaderPaths)
                }
                continue
            }
            if line.isEmpty || line.hasPrefix("#") || line.hasPrefix("//") { continue }
            guard let eq = line.firstIndex(of: "=") else { continue }
            let key = line[..<eq].trimmingCharacters(in: .whitespaces)
            var value = line[line.index(after: eq)...].trimmingCharacters(in: .whitespaces)
            if let hash = value.firstIndex(of: "#"), !value.hasPrefix("\"") { value = String(value[..<hash]) }
            own.append((key, unquote(value.trimmingCharacters(in: .whitespaces))))
        }
        for (key, value) in own {
            entries[key] = value
            if key.hasPrefix("shader"), let i = Int(key.dropFirst("shader".count)) {
                shaderPaths[i] = resolve(value, dir)
            }
        }
    }

    // MARK: - .slang

    private static func declaredParameters(_ url: URL, depth: Int, seen: inout Set<String>, visited: inout Set<String>,
                                           order: inout [String]) {
        guard depth < 16, !visited.contains(url.path), let text = try? String(contentsOf: url, encoding: .utf8) else { return }
        visited.insert(url.path)
        let dir = url.deletingLastPathComponent()
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("#include") {
                let path = unquote(String(line.dropFirst("#include".count)).trimmingCharacters(in: .whitespaces))
                if !path.isEmpty {
                    declaredParameters(resolve(path, dir), depth: depth + 1,
                                       seen: &seen, visited: &visited, order: &order)
                }
            } else if line.hasPrefix("#pragma parameter") {
                let rest = line.dropFirst("#pragma parameter".count).trimmingCharacters(in: .whitespaces)
                if let name = rest.split(separator: " ", maxSplits: 1).first.map(String.init), !seen.contains(name) {
                    seen.insert(name)
                    order.append(name)
                }
            }
        }
        // a shader included by several passes is read once per pass, so allow it again for the next pass
        visited.remove(url.path)
    }

    /// MacGlass hands librashader rewritten copies with absolute paths, so both kinds occur.
    private static func resolve(_ path: String, _ dir: URL) -> URL {
        (path.hasPrefix("/") ? URL(fileURLWithPath: path) : dir.appendingPathComponent(path)).standardizedFileURL
    }

    private static func unquote(_ s: String) -> String {
        var t = s
        if t.hasPrefix("\"") { t.removeFirst() }
        if let q = t.firstIndex(of: "\"") { t = String(t[..<q]) }
        return t
    }
}

/// What `ordered` needs from a parameter (MGShaderParameter conforms below; the self-test uses it too).
protocol MGShaderParameterLike { var paramName: String { get } }
extension MGShaderParameter: MGShaderParameterLike { var paramName: String { name } }
