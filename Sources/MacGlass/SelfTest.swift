// MacGlass - headless self-test (run by CI): library scan, path resolution, librashader, Bilinear Filter.
// SPDX-License-Identifier: GPL-3.0-only
import AppKit
import LibraBridge
import Metal

enum SelfTest {
    private static var failures = 0

    private static func check(_ ok: Bool, _ message: String) {
        print((ok ? "PASS " : "FAIL ") + message)
        if !ok { failures += 1 }
    }

    private static func note(_ message: String) {
        print("     " + message)
    }

    static func run(outDir: URL) -> Int32 {
        setvbuf(stdout, nil, _IOLBF, 0)
        try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        print("MacGlass \(appVersion) self-test")

        // librashader
        var libPath = ProcessInfo.processInfo.environment["MACGLASS_LIBRASHADER"] ?? ""
        if libPath.isEmpty, let fw = Bundle.main.privateFrameworksPath { libPath = fw + "/librashader.dylib" }
        let loadError = MGLibrashader.loadLibrary(path: libPath)
        check(loadError == nil, "load librashader (\(libPath))" + (loadError.map { ": \($0)" } ?? ""))
        if loadError == nil {
            note("librashader ABI \(MGLibrashader.abiVersion()), API \(MGLibrashader.apiVersion())")
        }

        // Libraries
        let customRoot = FileManager.default.temporaryDirectory.appendingPathComponent("MacGlass-selftest-custom-\(getpid())")
        let library = ShaderLibrary()
        library.rescan()
        for folder in library.root.folders {
            note("library \(folder.name): \(folder.allPresets().count) presets")
        }
        let raCount = library.root.folders.first { $0.name == ShaderLibrary.retroArchName }?.allPresets().count ?? 0
        let rcCount = library.root.folders.first { $0.name == ShaderLibrary.retroCrisisName }?.allPresets().count ?? 0
        check(raCount > 100, "RetroArch library has presets (\(raCount))")
        check(rcCount > 0, "Retro_Crisis library has presets (\(rcCount))")
        let exCount = library.root.folders.first { $0.name == ShaderLibrary.extrasName }?.allPresets().count ?? 0
        check(exCount > 0, "Extras library has presets (\(exCount))")
        let lolaCount = library.root.folders.first { $0.name == ShaderLibrary.lolaRetroName }?.allPresets().count ?? 0
        check(lolaCount >= 100, "Lola_Retro library has presets (\(lolaCount))")
        let vibeCount = library.root.folders.first { $0.name == ShaderLibrary.crtVibeName }?.allPresets().count ?? 0
        check(vibeCount == 13, "CRT_Vibe library has its 13 presets (\(vibeCount))")
        check(library.root.folders.map(\.name) == ["RetroArch", "Retro_Crisis", "Lola_Retro", "CRT_Vibe", "Extras", "Imported"],
              "browser shows RetroArch, Retro_Crisis, Lola_Retro, CRT_Vibe, Extras and Imported")

        // Path resolution: a custom preset pointing at RetroArch's shader folder.
        let custom = customRoot.appendingPathComponent("test")
        try? FileManager.default.createDirectory(at: custom, withIntermediateDirectories: true)
        let customPreset = custom.appendingPathComponent("shaders_slang-reference.slangp")
        try? """
        #reference "../../../RetroArch/shaders/shaders_slang/crt/crt-geom.slangp"
        CRTgamma = "2.2"
        """.write(to: customPreset, atomically: true, encoding: .utf8)
        let customPasses = custom.appendingPathComponent("shaders_slang-paths.slangp")
        try? """
        shaders = 1
        shader0 = "C:\\RetroArch\\shaders\\shaders_slang\\crt\\shaders\\crt-geom.slang"
        filter_linear0 = false
        """.write(to: customPasses, atomically: true, encoding: .utf8)
        // Imports are not copied (as in ShaderGlass): loaded from where they are, listed under "Imported".
        let stock = library.retroArchRoot.appendingPathComponent("stock.slang")
        for url in [customPreset, customPasses, stock] { library.addImport(url.path) }
        let imported = library.root.folders.first { $0.name == ShaderLibrary.customName }?.presets.count ?? 0
        check(imported == 3, "imported shaders are listed under Imported (\(imported))")
        // Update from 0.1.0-0.1.8 (only on CI: touches the real Application Support folder and settings).
        if ProcessInfo.processInfo.environment["CI"] == "true" {
            let legacy = ShaderLibrary.legacyCustomRoot
            try? FileManager.default.createDirectory(at: legacy.appendingPathComponent("old"), withIntermediateDirectories: true)
            try? "shaders = 0\n".write(to: legacy.appendingPathComponent("old/old.slangp"), atomically: true, encoding: .utf8)
            UserDefaults.standard.set(["Custom_Shader/old/old.slangp", legacy.path + "/old/old.slangp", stock.path],
                                      forKey: "Recent Imports")
            UserDefaults.standard.set("Custom_Shader/old/old.slangp", forKey: "Last Preset")
            AppController.migrateLegacyCustomFolder()
            check(!FileManager.default.fileExists(atPath: legacy.path), "old Custom_Shader folder is removed (moved to the Trash)")
            check(UserDefaults.standard.stringArray(forKey: "Recent Imports") == [stock.path], "old Custom_Shader entries are dropped from Recent imports")
            check(UserDefaults.standard.string(forKey: "Last Preset") == nil, "last preset in the old folder falls back to the default")
            UserDefaults.standard.removeObject(forKey: "Recent Imports")
        }
        var customEntries: [PresetEntry] = []
        for url in [customPreset, customPasses, stock] {
            do {
                let resolved = try library.loadablePath(for: url)
                check(resolved != url, url.pathExtension == "slang" ? "single .slang runs as a one-pass preset"
                      : "resolve shaders_slang paths in \(url.lastPathComponent)")
                customEntries.append(library.preset(forFile: url))
            } catch {
                check(false, "resolve \(url.lastPathComponent): \(error.localizedDescription)")
            }
        }

        // Parameters without a filter chain (also for presets where get_runtime_params fails).
        if loadError == nil {
            for key in ["RetroArch/crt/crt-geom.slangp", "RetroArch/crt/crt-geom-deluxe.slangp"] {
                guard let p = library.preset(forKey: key) else { check(false, "\(key) exists"); continue }
                var err: NSString? = nil
                let path = (try? library.loadablePath(for: p.url)) ?? p.url
                let params = MGFilterChain.parameters(presetPath: path.path, error: &err)
                check(params != nil, "read parameters of \(p.name): \(params?.count ?? 0)" + ((err as String?).map { " (\($0))" } ?? ""))
            }
        }

        presetParamsTest(library: library)

        // Metal
        guard let device = MTLCreateSystemDefaultDevice() else {
            note("No Metal device on this machine - skipping render tests.")
            return finish()
        }
        note("Metal device: \(device.name)")
        guard let renderer = try? Renderer(device: device) else {
            check(false, "create renderer")
            return finish()
        }
        check(true, "create renderer (built-in Metal shaders compile)")

        bilinearTest(renderer: renderer, device: device)

        guard loadError == nil else { return finish() }
        let pattern = testPattern(device: device, width: 640, height: 480)
        var required: [PresetEntry] = ["RetroArch/crt/crt-geom.slangp", "RetroArch/crt/newpixie-crt.slangp",
                                       "RetroArch/crt/crt-geom-deluxe.slangp", "RetroArch/crt/crt-guest-advanced.slangp",
                                       "Extras/FakeHDR.slangp", "Extras/MotionBlur.slangp",
                                       "Lola_Retro/systems/curved/snes.slangp",
                                       "Lola_Retro/lite/systems/flat/playstation.slangp",
                                       "Lola_Retro/super-lite/curved/consumer-tv-composite.slangp",
                                       "CRT_Vibe/grille-3d-modern.slangp",
                                       "CRT_Vibe/notexture-any-game.slangp",
                                       "CRT_Vibe/shadow-pixelart.slangp"]
            .compactMap { library.preset(forKey: $0) }
        let rc = library.root.folders.first { $0.name == ShaderLibrary.retroCrisisName }?.allPresets() ?? []
        required += rc.prefix(2)
        required += customEntries
        for p in required {
            renderPreset(p, library: library, renderer: renderer, input: pattern, outDir: outDir, required: true)
        }
        if let snes = library.preset(forKey: "Lola_Retro/systems/curved/snes.slangp") {
            loadWhileBusyTest(renderer: renderer, preset: snes, library: library)
        }
        // A random sample of further presets (informational; some presets are known to be broken in librashader).
        var sample = library.allPresets.filter { !$0.key.contains("/bezel/") }.shuffled().prefix(8)
        sample.append(contentsOf: rc.dropFirst(2).shuffled().prefix(2))
        for p in sample {
            renderPreset(p, library: library, renderer: renderer, input: pattern, outDir: outDir, required: false)
        }
        try? FileManager.default.removeItem(at: customRoot)
        return finish()
    }

    private static func finish() -> Int32 {
        print(failures == 0 ? "Self-test passed." : "Self-test FAILED (\(failures)).")
        return failures == 0 ? 0 : 1
    }

    private static func renderPreset(_ p: PresetEntry, library: ShaderLibrary, renderer: Renderer, input: MTLTexture,
                                     outDir: URL, required: Bool) {
        let start = Date()
        let sem = DispatchSemaphore(value: 0)
        var outcome: Result<[MGShaderParameter], Error> = .failure(ShaderLibraryError.message("timeout"))
        do {
            let path = try library.loadablePath(for: p.url)
            renderer.loadPreset(at: path, values: [:]) { r in
                outcome = r
                sem.signal()
            }
            if sem.wait(timeout: .now() + 300) == .timedOut { outcome = .failure(ShaderLibraryError.message("timeout")) }
        } catch {
            outcome = .failure(error)
        }
        let label = "\(required ? "" : "(sample) ")\(p.key)"
        switch outcome {
        case .failure(let e):
            if required { check(false, "load \(label): \(e.localizedDescription)") } else { note("could not load \(label): \(e.localizedDescription)") }
            return
        case .success(let params):
            var rp = RenderParams()
            rp.inputScale = 2
            rp.freeScale = true
            let (image, error) = renderer.renderOffscreen(input: input, params: rp, outputW: 1280, outputH: 960)
            let secs = String(format: "%.1fs", Date().timeIntervalSince(start))
            if let image {
                let name = p.key.replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: " ", with: "_") + ".png"
                if let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) {
                    try? data.write(to: outDir.appendingPathComponent(name))
                }
                let ok = !isBlack(image)
                if required { check(ok, "render \(label) (\(params.count) parameters, \(secs))") } else {
                    note("\(ok ? "rendered" : "black output from") \(label) (\(params.count) parameters, \(secs))")
                }
            } else if required {
                check(false, "render \(label): \(error ?? "no image")")
            } else {
                note("could not render \(label): \(error ?? "no image")")
            }
        }
    }

    /// A shader that renders slower than new frames arrive (Lola Retro on a big window) must not keep the
    /// render queue to itself: loading another preset has to get its turn ("loading" forever before).
    private static func loadWhileBusyTest(renderer: Renderer, preset: PresetEntry, library: ShaderLibrary) {
        guard let path = try? library.loadablePath(for: preset.url) else { check(false, "busy load: path"); return }
        final class Flag { let lock = NSLock(); var on = true
            var value: Bool { lock.lock(); defer { lock.unlock() }; return on }
            func stop() { lock.lock(); on = false; lock.unlock() } }
        let running = Flag()
        renderer.renderQueue.sync { renderer.frameOverride = { usleep(25_000) } } // 25 ms per frame
        let feeder = Thread {
            while running.value { renderer.tick(); usleep(5_000) }                // a new frame every 5 ms
        }
        feeder.start()
        usleep(200_000)
        let sem = DispatchSemaphore(value: 0)
        var loaded = false
        let start = Date()
        renderer.loadPreset(at: path, values: [:]) { r in
            if case .success = r { loaded = true }
            sem.signal()
        }
        let timedOut = sem.wait(timeout: .now() + 60) == .timedOut
        running.stop()
        usleep(200_000)
        renderer.renderQueue.sync { renderer.frameOverride = nil }
        check(!timedOut && loaded, String(format: "load a preset while frames arrive faster than they render (%@ after %.1f s)",
                                          timedOut ? "timed out" : "done", Date().timeIntervalSince(start)))
    }

    /// Parameter window: preset values (incl. #reference) and declaration order.
    private static func presetParamsTest(library: ShaderLibrary) {
        let curved = library.lolaRetroRoot.appendingPathComponent("systems/curved/snes.slangp")
        let flat = library.lolaRetroRoot.appendingPathComponent("systems/flat/snes.slangp")
        let c = PresetParams.read(curved), f = PresetParams.read(flat)
        check(c.values["LR_CURV_X"] == 0.045 && f.values["LR_CURV_X"] == 0,
              "preset values: Lola snes curvature curved \(c.values["LR_CURV_X"] ?? -1), flat \(f.values["LR_CURV_X"] ?? -1)")
        let ci = c.order.firstIndex(of: "LR_CABLE") ?? -1, gi = c.order.firstIndex(of: "LR_CURV_X") ?? -1
        check(c.order.count >= 30 && ci >= 0 && gi > ci,
              "declaration order: \(c.order.count) parameters, Cable (\(ci)) before Curvature (\(gi))")
        if let p = MGFilterChain.parameters(presetPath: curved.path, error: nil) {
            let sorted = PresetParams.ordered(p, order: c.order).map { p[$0].name }
            let unique = Set(p.map { $0.name })
            check(sorted.count == unique.count && Set(sorted) == unique
                  && Array(sorted.prefix(3)) == Array(c.order.filter { unique.contains($0) }.prefix(3)),
                  "librashader parameters (\(p.count) incl. one per pass) deduplicated and sorted: \(sorted.count), \(sorted.prefix(4).joined(separator: ", "))")
        }
        // #reference: the referencing preset's own value wins
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("mg-ref-test", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let base = dir.appendingPathComponent("base.slangp"), child = dir.appendingPathComponent("child.slangp")
        try? "shaders = 1\nshader0 = x.slang\nA = 1.0\nB = \"2.5\"\n".write(to: base, atomically: true, encoding: .utf8)
        try? "#reference \"base.slangp\"\nA = 3.0\n".write(to: child, atomically: true, encoding: .utf8)
        let r = PresetParams.read(child)
        check(r.values["A"] == 3 && r.values["B"] == 2.5, "#reference: A \(r.values["A"] ?? -1) (3), B \(r.values["B"] ?? -1) (2.5)")
    }

    /// Bilinear Filter: a 1-pixel checkerboard at Pixel Size x2 must average to grey (footprint), while
    /// point sampling keeps pure black/white.
    private static func bilinearTest(renderer: Renderer, device: MTLDevice) {
        let size = 64
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: size, height: size, mipmapped: false)
        d.usage = [.shaderRead]
        d.storageMode = device.hasUnifiedMemory ? .shared : .managed
        guard let tex = device.makeTexture(descriptor: d) else { check(false, "bilinear test texture"); return }
        var bytes = [UInt8](repeating: 255, count: size * size * 4)
        for y in 0..<size {
            for x in 0..<size where (x + y) % 2 == 1 {
                let i = (y * size + x) * 4
                bytes[i] = 0; bytes[i + 1] = 0; bytes[i + 2] = 0
            }
        }
        tex.replace(region: MTLRegionMake2D(0, 0, size, size), mipmapLevel: 0, withBytes: bytes, bytesPerRow: size * 4)

        renderer.unloadPreset()
        for bilinear in [false, true] {
            var p = RenderParams()
            p.inputScale = 2
            p.bilinear = bilinear
            let (image, error) = renderer.renderOffscreen(input: tex, params: p, outputW: size, outputH: size)
            guard let image, let px = pixels(image) else {
                check(false, "bilinear \(bilinear ? "on" : "off"): \(error ?? "no image")")
                continue
            }
            let greens = stride(from: 1, to: px.count, by: 4).map { Int(px[$0]) }
            let minV = greens.min() ?? 0, maxV = greens.max() ?? 0
            if bilinear {
                check(minV >= 120 && maxV <= 135, "Bilinear Filter averages the source footprint (values \(minV)...\(maxV), expected ~128)")
            } else {
                check(minV == 0 || maxV == 255, "point sampling without Bilinear Filter (values \(minV)...\(maxV))")
                check(Set(greens).isSubset(of: [0, 255]), "point sampling keeps pure black/white")
            }
        }
    }

    private static func pixels(_ image: CGImage) -> [UInt8]? {
        let w = image.width, h = image.height
        var data = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &data, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return data
    }

    private static func isBlack(_ image: CGImage) -> Bool {
        guard let px = pixels(image) else { return true }
        var sum = 0
        for i in stride(from: 0, to: px.count, by: 4) { sum += Int(px[i]) + Int(px[i + 1]) + Int(px[i + 2]) }
        return sum < px.count / 4 // average below ~1/3 of a step per channel
    }

    /// Colour bars with a gradient, as a stand-in for a game picture.
    private static func testPattern(device: MTLDevice, width: Int, height: Int) -> MTLTexture {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
        d.usage = [.shaderRead]
        d.storageMode = device.hasUnifiedMemory ? .shared : .managed
        let tex = device.makeTexture(descriptor: d)!
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let bars: [(UInt8, UInt8, UInt8)] = [(255, 255, 255), (255, 255, 0), (0, 255, 255), (0, 255, 0),
                                              (255, 0, 255), (255, 0, 0), (0, 0, 255), (40, 40, 40)]
        for y in 0..<height {
            for x in 0..<width {
                let i = (y * width + x) * 4
                let c = bars[x * bars.count / width]
                let f = y < height * 3 / 4 ? 1.0 : Double(x) / Double(width)
                bytes[i] = UInt8(Double(c.2) * f)
                bytes[i + 1] = UInt8(Double(c.1) * f)
                bytes[i + 2] = UInt8(Double(c.0) * f)
                bytes[i + 3] = 255
            }
        }
        tex.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: bytes, bytesPerRow: width * 4)
        return tex
    }
}
