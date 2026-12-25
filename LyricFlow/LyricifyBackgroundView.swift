//
//  LyricifyBackgroundView.swift
//  LyricFlow
//
//  Ported from Lyricify Backgrounds
//  (https://github.com/WXRIW/Lyricify-Backgrounds):
//  "Apple Music Inspired - iOS" and "Apple Music
//  Inspired - iOS Classic". Three artwork layers
//  rotate over an aspect-fill copy, under a wide
//  separable Gaussian blur and the material treatment;
//  in lyrics mode the blurred material is also drawn
//  through the pinch mesh. The HLSL shaders
//  (AppleMusicIosBackground.hlsl /
//  AppleMusicIosClassicBackground.hlsl) are translated
//  to Metal Shading Language, the mesh generation
//  (AppleMusicIosMesh.cs, shared by both variants) to
//  Swift, and the pass order and default parameters
//  follow the WinUI renderers. The hybrid variant
//  is LyricFlow's own: it keeps the pinch mesh but
//  replaces the rotating layers with scattered
//  colour pools sampled from the artwork by area.
//  The bass pulse uses
//  LyricFlow's audio level with the original's
//  image-scale formula (1 + 0.33 * power^2).
//
//  The AMLL-style variant is LyricFlow's own
//  implementation inspired by Apple Music-like
//  Lyrics (AMLL, https://github.com/Steve-xmh/
//  applemusic-like-lyrics) by SteveXMH, following
//  the same processing flow as AMLL's mesh-gradient
//  renderer: the artwork is shrunk to a 32x32
//  canvas, colour-treated there (contrast down,
//  saturation up, contrast up, brightness down),
//  box-blurred on that small canvas, then drawn
//  through a static warped mesh while the texture
//  itself slowly rotates underneath, finished with
//  a vignette and dither. No AMLL code or preset
//  tables are copied; the mesh warp and all code
//  here are LyricFlow's own.
//
//  Copyright (c) the Lyricify Backgrounds contributors.
//  Licensed under the Apache License, Version 2.0.
//  You may obtain a copy of the License at
//  http://www.apache.org/licenses/LICENSE-2.0
//

import SwiftUI
import MetalKit
import QuartzCore

enum LyricifyBackgroundVariant {
    case modern
    case classic
    /// LyricFlow's own hybrid (the user's request,
    /// 2026-12-21): the Lyricify pinch-mesh warp --
    /// including the one sharp diagonal wave -- over
    /// colours scattered pool-style like the current
    /// background instead of the rotating artwork
    /// layers, whose colours stack into strata. Pool
    /// colours are sampled from points spread evenly
    /// over the artwork, so each colour's share
    /// follows its area on the cover (a colour that
    /// covers little of the artwork stays small, and
    /// a cover with few colours stays natural), the
    /// way the blurred artwork itself picks colours.
    case hybrid
    /// Current colours, hybrid pattern (the user's
    /// request, 2026-12-25: make one with the
    /// current colouring and the hybrid pattern).
    /// The pool colours are the current background's
    /// own palette colours, treated exactly as its
    /// pools treat them, over its dominant-colour
    /// base; everything that makes the pattern --
    /// the pool homes, orbits and falloff, the blur
    /// passes, the pinch mesh and its wave -- is
    /// the hybrid's unchanged. The hybrid's own
    /// colour sampling and saturation treatment do
    /// not run, so the colours stay the current
    /// background's.
    case currentHybrid
    /// AMLL-style (the user's request, 2026-12-21,
    /// after finding AMLL's background the closest
    /// to Apple Music's): the artwork itself, colour-
    /// treated in AMLL's order and warped by a slowly
    /// drifting mesh, instead of rotating layers or
    /// scattered pools.
    case amll
}

/// A Lyricify background drawn with Metal over
/// whatever is behind it. If Metal or the shader is
/// unavailable the view stays transparent and the
/// existing background shows through.
struct LyricifyBackgroundView: UIViewRepresentable {
    var image: UIImage
    var trackId: String
    var variant: LyricifyBackgroundVariant
    /// The current background's pool colours, one
    /// per hybrid pool (alpha 0 where the palette
    /// has no colour for that pool), and its base
    /// colour. Only the current-colours variant
    /// reads them.
    var poolColors: [UIColor] = []
    var baseColor: UIColor = .black
    /// The current background's base gradient stops
    /// above and below baseColor (its middle stop).
    /// Only the current-colours variant reads them.
    var baseTopColor: UIColor = .black
    var baseBottomColor: UIColor = .black
    var lyricsMode: Bool
    /// Bass pulse (lyrics mode only, user setting).
    var pulse: Bool
    var audioLevel: Double
    /// While the player is dragged closed, time stops
    /// advancing (same pause as the pool background).
    var paused: Bool

    func makeCoordinator() -> LyricifyBackgroundRenderer {
        LyricifyBackgroundRenderer()
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView()
        view.device = context.coordinator.device
        view.delegate = context.coordinator
        view.colorPixelFormat = .bgra8Unorm
        view.framebufferOnly = true
        view.preferredFramesPerSecond = 30
        view.enableSetNeedsDisplay = false
        // The blur math below works in logical points
        // (see draw), so the drawable must really be
        // bounds * screen scale, not a 1x surface the
        // system then stretches.
        view.contentScaleFactor = UIScreen.main.scale
        view.autoResizeDrawable = true
        view.isOpaque = false
        view.backgroundColor = .clear
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        context.coordinator.update(
            image: image, trackId: trackId, variant: variant,
            poolColors: poolColors, baseColor: baseColor,
            baseTopColor: baseTopColor,
            baseBottomColor: baseBottomColor,
            lyricsMode: lyricsMode, pulse: pulse,
            audioLevel: audioLevel, paused: paused)
        view.isPaused = paused
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.update(
            image: image, trackId: trackId, variant: variant,
            poolColors: poolColors, baseColor: baseColor,
            baseTopColor: baseTopColor,
            baseBottomColor: baseBottomColor,
            lyricsMode: lyricsMode, pulse: pulse,
            audioLevel: audioLevel, paused: paused)
        view.isPaused = paused
        if paused {
            // Render one frozen frame so artwork or size
            // changes still show while time is stopped.
            view.draw()
        }
    }
}

final class LyricifyBackgroundRenderer: NSObject, MTKViewDelegate {
    let device: MTLDevice?
    private let queue: MTLCommandQueue?
    private let pipelines: Pipelines?

    private var variant: LyricifyBackgroundVariant = .modern
    private var lyricsMode = false
    private var pulse = false
    private var audioLevel: Double = 0
    private var paused = false

    private var currentArtwork: MTLTexture?
    private var previousArtwork: MTLTexture?
    // The AMLL-style variant's own artwork: the cover
    // shrunk to 32x32, colour-treated and box-blurred
    // on that small canvas (see makeAmllTexture).
    private var currentAmllArtwork: MTLTexture?
    private var previousAmllArtwork: MTLTexture?
    private var lastImage: UIImage?
    private var lastTrackId: String?
    // Current-colours variant: seven pool colours
    // plus the base gradient's middle, top and
    // bottom stops, current and previous, packed
    // for the hybrid fragment shader. The previous
    // set crossfades with the artwork.
    private var currentPoolColors: [SIMD4<Float>] =
        [SIMD4<Float>](repeating: SIMD4<Float>(0, 0, 0, 0), count: 10)
    private var previousPoolColors: [SIMD4<Float>] =
        [SIMD4<Float>](repeating: SIMD4<Float>(0, 0, 0, 0), count: 10)
    private var transitionStart: Double = 0
    private var hasArtwork = false

    private var animationTime: Double = 0
    private var lastTimestamp: Double = 0

    private var rotationSurface: MTLTexture?
    private var horizontalBlurSurface: MTLTexture?
    private var verticalBlurSurface: MTLTexture?
    private var surfaceWidth = 0
    private var surfaceHeight = 0

    private var meshVertexBuffer: MTLBuffer?
    private var meshIndexBuffer: MTLBuffer?
    private var meshIndexCount = 0
    private var meshIsVertical: Bool?
    private var meshVariant: LyricifyBackgroundVariant?
    private var amllMeshVertexBuffer: MTLBuffer?
    private var amllMeshIndexBuffer: MTLBuffer?
    private var amllMeshIndexCount = 0
    // Random preset slot chosen once, like the
    // original renderer: portrait resolves the slot
    // to one of four meshes, landscape uses it as-is.
    private let presetSlot = Int.random(in: 0..<5)

    // Defaults from the WinUI renderers and the public
    // settings: rotation scale 1, blur scale 1, modern
    // blur sigma 80 ordinary / 42.5 lyrics, classic
    // blur sigma 40, kernel sigma 42.5, blur surfaces
    // downsampled by 4 * max(1, sigma / 42.5), dark
    // black scrim 0.4, dither strength 1 (modern),
    // artwork crossfade 0.5s, pinch texture scale 1
    // portrait / 0.8 landscape, mesh subdivision 2
    // (modern) / 3 (classic).
    private static let gaussianKernelSigma: Float = 42.5
    private static let blurSurfaceDownsample: Float = 4
    private static let blackScrimAlpha: Float = 0.4
    private static let artworkTransitionSeconds: Double = 0.5

    override init() {
        device = MTLCreateSystemDefaultDevice()
        queue = device?.makeCommandQueue()
        if let device {
            pipelines = Pipelines.shared(device: device)
        } else {
            pipelines = nil
        }
        super.init()
    }

    func update(
        image: UIImage, trackId: String,
        variant: LyricifyBackgroundVariant,
        poolColors: [UIColor], baseColor: UIColor,
        baseTopColor: UIColor, baseBottomColor: UIColor,
        lyricsMode: Bool,
        pulse: Bool, audioLevel: Double, paused: Bool
    ) {
        self.variant = variant
        self.lyricsMode = lyricsMode
        self.pulse = pulse
        self.audioLevel = audioLevel
        self.paused = paused
        let packed = Self.packPoolColors(
            poolColors: poolColors, baseColor: baseColor,
            baseTopColor: baseTopColor,
            baseBottomColor: baseBottomColor)
        guard let device else { return }
        let imageChanged = lastImage !== image
        let trackChanged = lastTrackId != trackId
        guard imageChanged || trackChanged else {
            // The palette can land after the artwork;
            // take the colours without a crossfade.
            currentPoolColors = packed
            return
        }
        previousPoolColors = hasArtwork ? currentPoolColors : packed
        currentPoolColors = packed
        lastImage = image
        lastTrackId = trackId
        guard let texture = Self.makeTexture(image: image, device: device) else {
            return
        }
        let amllTexture = Self.makeAmllTexture(image: image, device: device)
        if hasArtwork {
            previousArtwork = currentArtwork
            previousAmllArtwork = currentAmllArtwork
            transitionStart = animationTime
        } else {
            previousArtwork = texture
            previousAmllArtwork = amllTexture
            hasArtwork = true
        }
        currentArtwork = texture
        currentAmllArtwork = amllTexture
    }

    private static func packPoolColors(
        poolColors: [UIColor], baseColor: UIColor,
        baseTopColor: UIColor, baseBottomColor: UIColor
    ) -> [SIMD4<Float>] {
        func components(_ color: UIColor) -> SIMD4<Float> {
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            guard color.getRed(
                &red, green: &green, blue: &blue, alpha: &alpha)
            else { return SIMD4<Float>(0, 0, 0, 0) }
            return SIMD4<Float>(
                Float(red), Float(green), Float(blue), Float(alpha))
        }
        var packed = (0..<7).map { index in
            index < poolColors.count
                ? components(poolColors[index])
                : SIMD4<Float>(0, 0, 0, 0)
        }
        packed.append(components(baseColor))
        packed.append(components(baseTopColor))
        packed.append(components(baseBottomColor))
        return packed
    }

    private static func makeTexture(image: UIImage, device: MTLDevice) -> MTLTexture? {
        guard let cgImage = image.cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        guard width > 0, height > 0 else { return nil }
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false)
        descriptor.usage = [.shaderRead]
        guard let texture = device.makeTexture(descriptor: descriptor) else { return nil }
        texture.replace(
            region: MTLRegionMake2D(0, 0, width, height),
            mipmapLevel: 0,
            withBytes: pixels,
            bytesPerRow: width * 4)
        return texture
    }

    /// The AMLL-style artwork texture, following
    /// AMLL's processing flow with LyricFlow's own
    /// code: shrink the cover to a 32x32 canvas
    /// first, so its colours are averaged before
    /// anything else happens, colour-treat that
    /// small canvas (contrast 0.4, saturation 3.0
    /// with Rec. 601 luma, contrast 1.7, brightness
    /// 0.75, clamped to bytes), then box-blur it
    /// (radius 2, four passes). Treating the 160px
    /// artwork instead left a colourful cover's
    /// stripes standing as saturated bands (the
    /// user's ANTENNA screenshot); on the averaged
    /// canvas the same numbers land melted and calm,
    /// and a cover with few colours keeps its hue
    /// instead of crushing to grey.
    private static func makeAmllTexture(
        image: UIImage, device: MTLDevice
    ) -> MTLTexture? {
        guard let cgImage = image.cgImage else { return nil }
        let side = 32
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let context = CGContext(
            data: &pixels,
            width: side,
            height: side,
            bitsPerComponent: 8,
            bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        context.interpolationQuality = .low
        context.draw(
            cgImage, in: CGRect(x: 0, y: 0, width: side, height: side))
        // Bytes are B, G, R, A (premultipliedFirst,
        // little-endian). The treatment works on the
        // colour channels in 0...255, like a canvas.
        for index in stride(from: 0, to: pixels.count, by: 4) {
            var blue = Float(pixels[index])
            var green = Float(pixels[index + 1])
            var red = Float(pixels[index + 2])
            red = (red - 128) * 0.4 + 128
            green = (green - 128) * 0.4 + 128
            blue = (blue - 128) * 0.4 + 128
            let luma = red * 0.3 + green * 0.59 + blue * 0.11
            red = luma + (red - luma) * 3.0
            green = luma + (green - luma) * 3.0
            blue = luma + (blue - luma) * 3.0
            red = (red - 128) * 1.7 + 128
            green = (green - 128) * 1.7 + 128
            blue = (blue - 128) * 1.7 + 128
            pixels[index] = UInt8(min(max(blue * 0.75, 0), 255))
            pixels[index + 1] = UInt8(min(max(green * 0.75, 0), 255))
            pixels[index + 2] = UInt8(min(max(red * 0.75, 0), 255))
            pixels[index + 3] = 255
        }
        // Separable box blur, radius 2, four passes,
        // edges clamped -- the melt that makes the
        // small canvas read as one colour field.
        let radius = 2
        for _ in 0..<4 {
            var blurred = pixels
            for y in 0..<side {
                for x in 0..<side {
                    var sum = [Float](repeating: 0, count: 4)
                    for offset in -radius...radius {
                        let sampleX = min(max(x + offset, 0), side - 1)
                        let base = (y * side + sampleX) * 4
                        for channel in 0..<4 {
                            sum[channel] += Float(pixels[base + channel])
                        }
                    }
                    let base = (y * side + x) * 4
                    for channel in 0..<4 {
                        blurred[base + channel] =
                            UInt8(sum[channel] / Float(radius * 2 + 1))
                    }
                }
            }
            pixels = blurred
            for y in 0..<side {
                for x in 0..<side {
                    var sum = [Float](repeating: 0, count: 4)
                    for offset in -radius...radius {
                        let sampleY = min(max(y + offset, 0), side - 1)
                        let base = (sampleY * side + x) * 4
                        for channel in 0..<4 {
                            sum[channel] += Float(pixels[base + channel])
                        }
                    }
                    let base = (y * side + x) * 4
                    for channel in 0..<4 {
                        blurred[base + channel] =
                            UInt8(sum[channel] / Float(radius * 2 + 1))
                    }
                }
            }
            pixels = blurred
        }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: side, height: side,
            mipmapped: false)
        descriptor.usage = [.shaderRead]
        guard let texture = device.makeTexture(descriptor: descriptor)
        else { return nil }
        texture.replace(
            region: MTLRegionMake2D(0, 0, side, side),
            mipmapLevel: 0,
            withBytes: pixels,
            bytesPerRow: side * 4)
        return texture
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        // Surfaces and mesh are (re)created lazily in
        // draw from the drawable size.
    }

    private var blurSigma: Float {
        switch variant {
        case .modern: return lyricsMode ? 42.5 : 80
        // The hybrid's pool field is already smooth, so
        // the modern blur on top of it only averaged the
        // pools back into one thin tone (the user's
        // ANTENNA screenshot: a colourful cover over a
        // near-uniform pale brown). Half the radius
        // keeps the pools distinct; the mesh pattern
        // and pool placement are unchanged.
        case .hybrid, .currentHybrid: return lyricsMode ? 22 : 40
        // The AMLL-style variant does not use these
        // blur passes at all: its artwork arrives
        // pre-blurred from the 32x32 canvas (see
        // makeAmllTexture) and is drawn straight
        // through its mesh. The value is unused.
        case .amll: return 40
        case .classic: return 40
        }
    }

    func draw(in view: MTKView) {
        let now = CACurrentMediaTime()
        if lastTimestamp > 0, !paused {
            animationTime += min(now - lastTimestamp, 0.1)
        }
        lastTimestamp = now

        guard let device, let queue, let pipelines,
              let currentArtwork,
              let drawable = view.currentDrawable,
              let outputDescriptor = view.currentRenderPassDescriptor
        else { return }

        let outputWidth = drawable.texture.width
        let outputHeight = drawable.texture.height
        guard outputWidth > 0, outputHeight > 0 else { return }
        ensureSurfaces(device: device, outputWidth: outputWidth, outputHeight: outputHeight)
        guard let rotationSurface, let horizontalBlurSurface, let verticalBlurSurface
        else { return }

        let isVertical = outputHeight >= outputWidth
        // The hybrid keeps the mesh warp in both modes:
        // the wave pattern is the part the user liked.
        if lyricsMode || variant == .hybrid
            || variant == .currentHybrid {
            ensureMesh(device: device, isVertical: isVertical)
        }
        if variant == .amll {
            ensureAmllMesh(device: device)
        }

        let aspect = Float(outputWidth) / Float(outputHeight)
        // The classic renderer uses its own view scale
        // (mirrored x, y = aspect); the modern one is
        // aspect-fill. The port originally used the
        // modern scale for both.
        let viewScale: SIMD2<Float> = variant == .classic
            ? SIMD2<Float>(-(aspect < 1 ? 1 / aspect : 1), aspect)
            : (aspect >= 1
                ? SIMD2<Float>(1, aspect)
                : SIMD2<Float>(1 / aspect, 1))
        // The original sigma is an absolute logical-pixel
        // radius tuned on a desktop window (the demo
        // preview is ~1200 logical px wide): the formula
        // gives an effective sigma of 4 * sigma output
        // pixels regardless of window size. On a phone
        // (393pt wide) that same absolute radius covers
        // three times the fraction of the width and the
        // artwork colours mix into one flat tone (the
        // user's norn screenshot: a colourful cover over
        // a near-uniform brown). Scaling by the logical
        // width against the full 1200pt tuning width
        // overshot the other way once the shader
        // actually drew (the user's Yes! Tokyo
        // screenshot: hard-edged blue/orange/cyan pools,
        // far more vivid than Apple Music's calm drift),
        // so the reference is 600pt: a phone gets about
        // two thirds of the desktop radius -- twice the
        // blur of the 1200pt reference -- and windows
        // 600pt or wider keep the original value.
        let logicalWidth = Float(outputWidth)
            / Float(max(view.contentScaleFactor, 1))
        let widthScale = min(1, logicalWidth / 600)
        let targetSigma = blurSigma * Self.blurSurfaceDownsample
            * widthScale
        let blurScale = SIMD2<Float>(
            targetSigma * Float(rotationSurface.width)
                / (Float(outputWidth) * Self.gaussianKernelSigma),
            targetSigma * Float(rotationSurface.height)
                / (Float(outputHeight) * Self.gaussianKernelSigma))
        let transitionMix: Float
        if previousArtwork != nil {
            let progress = (animationTime - transitionStart)
                / Self.artworkTransitionSeconds
            transitionMix = Float(min(max(progress, 0), 1))
        } else {
            transitionMix = 1
        }
        // Bass pulse: the original derives the image
        // scale from smoothed spectrum power as
        // 1 + 0.33 * power^2 (pulse scale 1). Here the
        // power is LyricFlow's audio level through the
        // same smootherstep the original applies, at
        // about an eighth of the original's depth
        // (the user's reports, 2026-12-25: the pulse
        // movement is too big, then still too strong
        // at half depth, then far too much movement
        // and too big again at a quarter).
        var imageScale: Float = 1
        if lyricsMode, pulse, !paused {
            let level = Float(min(max(audioLevel, 0), 1))
            let power = level * level * level
                * (level * (level * 6 - 15) + 10)
            imageScale = 1 + 0.04 * power * power
        }
        // Classic always samples the central 0.8 of the
        // backdrop (ClassicTextureScale); modern uses 1
        // in portrait and 0.8 in landscape.
        let pinchTextureScale: Float = variant == .classic
            ? 0.8
            : (isVertical ? 1 : 0.8)
        let pinchTextureOffset = (1 - pinchTextureScale) * 0.5
        var uniforms = Uniforms(
            time: Float(animationTime),
            transitionMix: transitionMix,
            viewScale: viewScale,
            blackScrimAlpha: Self.blackScrimAlpha,
            ditherStrength: 1,
            blurScale: blurScale,
            imageScale: imageScale,
            rotationScale: 1,
            variant: variant == .classic ? 1
                : (variant == .hybrid ? 2
                    : (variant == .amll ? 3
                        : (variant == .currentHybrid ? 4 : 0))),
            lyricsMode: lyricsMode ? 1 : 0,
            pinchTransform: SIMD4<Float>(
                pinchTextureScale, pinchTextureScale,
                pinchTextureOffset, pinchTextureOffset),
            darkAppearanceMix: 1)

        guard let commandBuffer = queue.makeCommandBuffer() else { return }

        if variant == .amll {
            // AMLL's flow end to end: the pre-treated,
            // pre-blurred 32x32 artwork drawn straight
            // through the static warped mesh, with the
            // texture slowly rotating underneath it in
            // the fragment shader. No rotation layers,
            // no Gaussian blur passes, no material
            // saturation cut or scrim on top -- those
            // were what made it read as a bright
            // rainbow instead of Apple Music's calm.
            outputDescriptor.colorAttachments[0].loadAction = .clear
            outputDescriptor.colorAttachments[0].clearColor =
                MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
            if let currentAmllArtwork,
               let amllMeshVertexBuffer, let amllMeshIndexBuffer,
               amllMeshIndexCount > 0,
               let encoder = commandBuffer.makeRenderCommandEncoder(
                   descriptor: outputDescriptor) {
                encoder.setRenderPipelineState(pipelines.amllMesh)
                encoder.setVertexBytes(
                    &uniforms,
                    length: MemoryLayout<Uniforms>.stride, index: 0)
                encoder.setFragmentBytes(
                    &uniforms,
                    length: MemoryLayout<Uniforms>.stride, index: 0)
                encoder.setFragmentTexture(currentAmllArtwork, index: 0)
                encoder.setFragmentTexture(
                    previousAmllArtwork ?? currentAmllArtwork, index: 1)
                encoder.setVertexBuffer(
                    amllMeshVertexBuffer, offset: 0, index: 1)
                encoder.drawIndexedPrimitives(
                    type: .triangle,
                    indexCount: amllMeshIndexCount,
                    indexType: .uint16,
                    indexBuffer: amllMeshIndexBuffer,
                    indexBufferOffset: 0)
                encoder.endEncoding()
            }
            commandBuffer.present(drawable)
            commandBuffer.commit()
            return
        }

        if variant == .hybrid || variant == .currentHybrid {
            // Pool pass instead of the rotating layers:
            // scattered colour pools sampled from the
            // artwork by area, so the colours never
            // stack into the strata the rotation makes.
            encodePass(
                commandBuffer: commandBuffer,
                target: rotationSurface,
                pipeline: pipelines.hybridPools,
                uniforms: &uniforms,
                textures: [currentArtwork, previousArtwork ?? currentArtwork],
                instanceCount: 1,
                poolColors: currentPoolColors + previousPoolColors)
        } else {
            // Rotation pass: aspect-fill copy underneath,
            // then the three rotating layers instanced.
            encodePass(
                commandBuffer: commandBuffer,
                target: rotationSurface,
                pipeline: pipelines.artworkFill,
                uniforms: &uniforms,
                textures: [currentArtwork, previousArtwork ?? currentArtwork],
                instanceCount: 1)
            encodePass(
                commandBuffer: commandBuffer,
                target: rotationSurface,
                pipeline: pipelines.rotation,
                uniforms: &uniforms,
                textures: [currentArtwork, previousArtwork ?? currentArtwork],
                instanceCount: 3,
                clear: false)
        }

        encodePass(
            commandBuffer: commandBuffer,
            target: horizontalBlurSurface,
            pipeline: pipelines.blurHorizontal,
            uniforms: &uniforms,
            textures: [rotationSurface],
            instanceCount: 1)
        encodePass(
            commandBuffer: commandBuffer,
            target: verticalBlurSurface,
            pipeline: pipelines.blurVertical,
            uniforms: &uniforms,
            textures: [horizontalBlurSurface],
            instanceCount: 1)

        // Material pass to the drawable; in lyrics mode
        // the pinch mesh is drawn over it.
        outputDescriptor.colorAttachments[0].loadAction = .clear
        outputDescriptor.colorAttachments[0].clearColor =
            MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        if let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: outputDescriptor) {
            encoder.setRenderPipelineState(pipelines.material)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
            encoder.setFragmentTexture(verticalBlurSurface, index: 0)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6)
            if (lyricsMode || variant == .hybrid
                || variant == .currentHybrid) && variant != .amll,
               let meshVertexBuffer, let meshIndexBuffer, meshIndexCount > 0 {
                encoder.setRenderPipelineState(pipelines.pinch)
                encoder.setVertexBuffer(meshVertexBuffer, offset: 0, index: 1)
                encoder.drawIndexedPrimitives(
                    type: .triangle,
                    indexCount: meshIndexCount,
                    indexType: .uint16,
                    indexBuffer: meshIndexBuffer,
                    indexBufferOffset: 0)
            }
            encoder.endEncoding()
        }

        commandBuffer.present(drawable)
        commandBuffer.commit()
    }

    private func encodePass(
        commandBuffer: MTLCommandBuffer,
        target: MTLTexture,
        pipeline: MTLRenderPipelineState,
        uniforms: inout Uniforms,
        textures: [MTLTexture],
        instanceCount: Int,
        clear: Bool = true,
        poolColors: [SIMD4<Float>]? = nil
    ) {
        let descriptor = MTLRenderPassDescriptor()
        descriptor.colorAttachments[0].texture = target
        descriptor.colorAttachments[0].loadAction = clear ? .clear : .load
        descriptor.colorAttachments[0].clearColor =
            MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        descriptor.colorAttachments[0].storeAction = .store
        guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor)
        else { return }
        encoder.setRenderPipelineState(pipeline)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
        for (index, texture) in textures.enumerated() {
            encoder.setFragmentTexture(texture, index: index)
        }
        if let poolColors {
            poolColors.withUnsafeBytes { bytes in
                if let baseAddress = bytes.baseAddress {
                    encoder.setFragmentBytes(
                        baseAddress, length: bytes.count, index: 1)
                }
            }
        }
        encoder.drawPrimitives(
            type: .triangle, vertexStart: 0, vertexCount: 6, instanceCount: instanceCount)
        encoder.endEncoding()
    }

    private func ensureSurfaces(device: MTLDevice, outputWidth: Int, outputHeight: Int) {
        // Sized for the widest blur (modern ordinary,
        // sigma 80) so variant/mode switches do not
        // reallocate; the blur scale conversion keeps
        // each sigma exact at this size.
        let maximumKernelScale = max(1, Float(80) / Self.gaussianKernelSigma)
        let downsample = Self.blurSurfaceDownsample * maximumKernelScale
        let width = max(1, Int(Float(outputWidth) / downsample))
        let height = max(1, Int(Float(outputHeight) / downsample))
        guard width != surfaceWidth || height != surfaceHeight
                || rotationSurface == nil else { return }
        surfaceWidth = width
        surfaceHeight = height
        rotationSurface = Self.makeSurface(device: device, width: width, height: height)
        horizontalBlurSurface = Self.makeSurface(device: device, width: width, height: height)
        verticalBlurSurface = Self.makeSurface(device: device, width: width, height: height)
    }

    private static func makeSurface(
        device: MTLDevice, width: Int, height: Int
    ) -> MTLTexture? {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba16Float, width: width, height: height, mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .private
        return device.makeTexture(descriptor: descriptor)
    }

    private func ensureMesh(device: MTLDevice, isVertical: Bool) {
        guard meshIsVertical != isVertical || meshVariant != variant
                || meshVertexBuffer == nil else { return }
        meshIsVertical = isVertical
        meshVariant = variant
        let presetIndex = isVertical
            ? LyricifyMesh.resolvePortraitPreset(slot: presetSlot)
            : presetSlot
        let mesh = LyricifyMesh.create(
            presetIndex: presetIndex,
            isVertical: isVertical,
            subdivisionLevels: variant == .classic ? 3 : 2)
        meshVertexBuffer = device.makeBuffer(
            bytes: mesh.vertices,
            length: mesh.vertices.count * MemoryLayout<Float>.stride)
        meshIndexBuffer = device.makeBuffer(
            bytes: mesh.indices,
            length: mesh.indices.count * MemoryLayout<UInt16>.stride)
        meshIndexCount = mesh.indices.count
    }

    /// The AMLL-style mesh: a static warp, baked
    /// into the vertices once, the way AMLL's
    /// control-point mesh never moves -- only the
    /// texture drifts over it. The warp here is
    /// LyricFlow's own: a few broad, fixed swells
    /// with the edges pinned, so the mesh always
    /// covers the screen and the colour field
    /// melts instead of banding. (The first version
    /// displaced vertices with travelling sine waves
    /// every frame, which is what read as the
    /// pattern and shape running wild.)
    private func ensureAmllMesh(device: MTLDevice) {
        guard amllMeshVertexBuffer == nil else { return }
        let divisions = 48
        var vertices: [Float] = []
        vertices.reserveCapacity((divisions + 1) * (divisions + 1) * 4)
        for row in 0...divisions {
            let v = Float(row) / Float(divisions)
            for column in 0...divisions {
                let u = Float(column) / Float(divisions)
                let envelope = sin(Float.pi * u) * sin(Float.pi * v)
                let warpX = envelope * (
                    0.22 * sin(2 * Float.pi * (0.5 * v) + 0.6)
                    + 0.10 * sin(2 * Float.pi * (0.5 * (u + v)) - 0.4))
                let warpY = envelope * (
                    0.20 * cos(2 * Float.pi * (0.5 * u) - 0.5)
                    + 0.10 * cos(2 * Float.pi * (0.5 * (u - v)) + 0.3))
                vertices.append(contentsOf: [
                    u * 2 - 1 + warpX, 1 - v * 2 + warpY, u, v])
            }
        }
        var indices: [UInt16] = []
        indices.reserveCapacity(divisions * divisions * 6)
        let stride = divisions + 1
        for row in 0..<divisions {
            for column in 0..<divisions {
                let topLeft = UInt16(row * stride + column)
                let topRight = topLeft + 1
                let bottomLeft = UInt16((row + 1) * stride + column)
                let bottomRight = bottomLeft + 1
                indices.append(contentsOf: [
                    topLeft, bottomLeft, topRight,
                    topRight, bottomLeft, bottomRight])
            }
        }
        amllMeshVertexBuffer = device.makeBuffer(
            bytes: vertices,
            length: vertices.count * MemoryLayout<Float>.stride)
        amllMeshIndexBuffer = device.makeBuffer(
            bytes: indices,
            length: indices.count * MemoryLayout<UInt16>.stride)
        amllMeshIndexCount = indices.count
    }

    private struct Uniforms {
        var time: Float
        var transitionMix: Float
        var viewScale: SIMD2<Float>
        var blackScrimAlpha: Float
        var ditherStrength: Float
        var blurScale: SIMD2<Float>
        var imageScale: Float
        var rotationScale: Float
        var variant: Float
        var lyricsMode: Float
        var pinchTransform: SIMD4<Float>
        var darkAppearanceMix: Float
    }

    private struct Pipelines {
        var artworkFill: MTLRenderPipelineState
        var rotation: MTLRenderPipelineState
        var blurHorizontal: MTLRenderPipelineState
        var blurVertical: MTLRenderPipelineState
        var material: MTLRenderPipelineState
        var pinch: MTLRenderPipelineState
        var hybridPools: MTLRenderPipelineState
        var amllMesh: MTLRenderPipelineState

        private static var cached: Pipelines?
        private static var cacheFailed = false

        static func shared(device: MTLDevice) -> Pipelines? {
            if let cached { return cached }
            if cacheFailed { return nil }
            let library: MTLLibrary
            do {
                library = try device.makeLibrary(
                    source: shaderSource, options: nil)
            } catch {
                // A silent fallback here looks exactly
                // like "the background did not port":
                // the pool gradient shows instead. Log
                // it so a device failure is readable.
                AppLog.log("Lyricify背景シェーダーのコンパイル失敗: \(error.localizedDescription)")
                cacheFailed = true
                return nil
            }
            func pipeline(
                vertex: String, fragment: String, format: MTLPixelFormat
            ) -> MTLRenderPipelineState? {
                guard let vertexFunction = library.makeFunction(name: vertex),
                      let fragmentFunction = library.makeFunction(name: fragment)
                else { return nil }
                let descriptor = MTLRenderPipelineDescriptor()
                descriptor.vertexFunction = vertexFunction
                descriptor.fragmentFunction = fragmentFunction
                descriptor.colorAttachments[0].pixelFormat = format
                return try? device.makeRenderPipelineState(descriptor: descriptor)
            }
            guard let artworkFill = pipeline(
                    vertex: "artworkFillVertex", fragment: "rotationFragment",
                    format: .rgba16Float),
                  let rotation = pipeline(
                    vertex: "rotationVertex", fragment: "rotationFragment",
                    format: .rgba16Float),
                  let blurHorizontal = pipeline(
                    vertex: "fullscreenVertex", fragment: "blurHorizontalFragment",
                    format: .rgba16Float),
                  let blurVertical = pipeline(
                    vertex: "fullscreenVertex", fragment: "blurVerticalFragment",
                    format: .rgba16Float),
                  let material = pipeline(
                    vertex: "fullscreenVertex", fragment: "materialFragment",
                    format: .bgra8Unorm),
                  let pinch = pipeline(
                    vertex: "pinchVertex", fragment: "materialFragment",
                    format: .bgra8Unorm),
                  let hybridPools = pipeline(
                    vertex: "fullscreenVertex", fragment: "hybridFragment",
                    format: .rgba16Float),
                  let amllMesh = pipeline(
                    vertex: "amllMeshVertex", fragment: "amllMeshFragment",
                    format: .bgra8Unorm)
            else {
                cacheFailed = true
                return nil
            }
            let pipelines = Pipelines(
                artworkFill: artworkFill,
                rotation: rotation,
                blurHorizontal: blurHorizontal,
                blurVertical: blurVertical,
                material: material,
                pinch: pinch,
                hybridPools: hybridPools,
                amllMesh: amllMesh)
            cached = pipelines
            return pipelines
        }
    }

    // Translated from AppleMusicIosBackground.hlsl and
    // AppleMusicIosClassicBackground.hlsl; the variant
    // uniform selects the classic branches.
    private static let shaderSource = """
    #include <metal_stdlib>
    using namespace metal;

    struct Uniforms {
        float time;
        float transitionMix;
        float2 viewScale;
        float blackScrimAlpha;
        float ditherStrength;
        float2 blurScale;
        float imageScale;
        float rotationScale;
        float variant;
        float lyricsMode;
        float4 pinchTransform;
        float darkAppearanceMix;
    };

    struct QuadOutput {
        float4 position [[position]];
        float2 uv;
    };

    static float2 quadPosition(uint vertexId) {
        float x = (vertexId == 2 || vertexId == 3 || vertexId == 4) ? 1.0 : -1.0;
        float y = (vertexId == 1 || vertexId == 2 || vertexId == 3) ? 1.0 : -1.0;
        return float2(x, y);
    }

    static QuadOutput makeQuad(float2 position, float2 uv) {
        QuadOutput output;
        output.position = float4(position, 0.0, 1.0);
        output.uv = uv;
        return output;
    }

    static float2 rotateCounterClockwise(float2 value, float angle) {
        float sine = sin(angle);
        float cosine = cos(angle);
        return float2(
            cosine * value.x - sine * value.y,
            sine * value.x + cosine * value.y);
    }

    static float2 rotateClockwise(float2 value, float angle) {
        float sine = sin(angle);
        float cosine = cos(angle);
        return float2(
            cosine * value.x + sine * value.y,
            -sine * value.x + cosine * value.y);
    }

    vertex QuadOutput rotationVertex(
        uint vertexId [[vertex_id]],
        uint instanceId [[instance_id]],
        constant Uniforms &uniforms [[buffer(0)]])
    {
        const float twoPi = 6.2831853071795864769;
        bool classic = uniforms.variant > 0.5 && uniforms.variant < 1.5;
        float timeScale = classic
            ? (instanceId == 1 ? 90.0 : (instanceId == 2 ? 70.0 : 120.0))
            : (instanceId == 1 ? 70.0 : (instanceId == 2 ? 90.0 : 120.0));
        float angle = uniforms.time * uniforms.rotationScale * twoPi / timeScale;

        float2 position = quadPosition(vertexId);
        float2 uv = float2(position.x * 0.5 + 0.5, 0.5 - position.y * 0.5);
        if (classic) {
            // Compose each model from clockwise rotation, 1.8x scale, and
            // translation. The second model passes through the same
            // rotation again to create its nested motion.
            float2 translation = instanceId == 1
                ? float2(-0.5, 0.7)
                : (instanceId == 2 ? float2(-0.95, -0.7) : float2(0.0, 0.0));
            position = rotateClockwise(position, angle);
            position *= 1.8;
            position += translation * 1.8;
            if (instanceId == 1) {
                position = rotateClockwise(position, angle);
            }
            position *= uniforms.viewScale;
        } else {
            // Apply one local rotation per model. The third model inherits
            // the first model's rotation while the second remains
            // independent. The model scale precedes translation, and the
            // view aspect transform precedes the parent rotation.
            float2 translation = instanceId == 1
                ? float2(-0.25, 0.15)
                : (instanceId == 2 ? float2(0.7, 0.7) : float2(0.0, 0.0));
            float scale = instanceId == 0 ? 1.4 : 0.7;
            position = rotateCounterClockwise(position, angle);
            position *= scale;
            position += translation;
            position *= uniforms.viewScale;
            if (instanceId == 2) {
                float parentAngle = uniforms.time * uniforms.rotationScale
                    * twoPi / 120.0;
                position = rotateCounterClockwise(position, parentAngle);
            }
        }
        position *= uniforms.imageScale;
        return makeQuad(position, uv);
    }

    // Fill gaps exposed by the rotating layers.
    vertex QuadOutput artworkFillVertex(
        uint vertexId [[vertex_id]],
        constant Uniforms &uniforms [[buffer(0)]])
    {
        float2 position = quadPosition(vertexId);
        float2 uv = float2(position.x * 0.5 + 0.5, 0.5 - position.y * 0.5);
        uv = (uv - 0.5) / uniforms.viewScale + 0.5;
        return makeQuad(position, uv);
    }

    vertex QuadOutput fullscreenVertex(uint vertexId [[vertex_id]])
    {
        float2 position = quadPosition(vertexId);
        float2 uv = float2(position.x * 0.5 + 0.5, 0.5 - position.y * 0.5);
        return makeQuad(position, uv);
    }

    struct PinchVertex {
        float2 from;
        float2 to;
        float2 uv;
    };

    vertex QuadOutput pinchVertex(
        uint vertexId [[vertex_id]],
        constant Uniforms &uniforms [[buffer(0)]],
        device const PinchVertex *vertices [[buffer(1)]])
    {
        const float pi = 3.14159265358979323846;
        const float meshWarpTimeScale = 5.0;
        float phase = acos(sin(uniforms.time * pi / meshWarpTimeScale)) / pi;
        float mixValue;
        if (uniforms.variant > 0.5 && uniforms.variant < 1.5) {
            float inversePhase = 1.0 - phase;
            mixValue =
                3.0 * inversePhase * inversePhase * phase * 0.18 +
                3.0 * inversePhase * phase * phase * 0.82 +
                phase * phase * phase;
        } else {
            mixValue = phase * phase * (3.0 - 2.0 * phase);
        }
        PinchVertex meshVertex = vertices[vertexId];
        float2 warpedPosition = mix(meshVertex.from, meshVertex.to, mixValue);
        float2 uv = meshVertex.uv * uniforms.pinchTransform.xy
            + uniforms.pinchTransform.zw;
        return makeQuad(warpedPosition, uv);
    }

    static float3 applyClassicSaturation(float3 color, float saturation)
    {
        // Half-precision Rec. 601 weights preserve the classic response.
        float luma = dot(
            color, float3(0.300048828125, 0.58984375, 0.1099853515625));
        return float3(luma) + (color - float3(luma)) * saturation;
    }

    fragment float4 rotationFragment(
        QuadOutput input [[stage_in]],
        texture2d<float> current [[texture(0)]],
        texture2d<float> previous [[texture(1)]],
        constant Uniforms &uniforms [[buffer(0)]])
    {
        constexpr sampler clampSampler(
            coord::normalized, address::clamp_to_edge, filter::linear);
        float3 currentColor = current.sample(clampSampler, input.uv).rgb;
        float3 previousColor = previous.sample(clampSampler, input.uv).rgb;
        float3 color = mix(previousColor, currentColor, uniforms.transitionMix);
        if (uniforms.variant > 0.5 && uniforms.variant < 1.5) {
            // Apply the first saturation pass before the blur.
            color = applyClassicSaturation(color, 1.3);
        }
        return float4(color, 1.0);
    }


    // Hybrid colour field (LyricFlow's own, not from
    // the Lyricify shaders): colour pools scattered
    // like the current background's, each pool's
    // colour sampled from a point spread evenly over
    // the artwork so colour shares follow artwork
    // area. The blur and material passes and the
    // pinch mesh then treat it exactly like the
    // rotating layers, so the wave pattern stays.
    static float3 hybridSaturate(float3 color, float saturation)
    {
        float luma = dot(
            color, float3(0.2126, 0.7152, 0.0722));
        return float3(luma)
            + (color - float3(luma)) * saturation;
    }

    static float3 hybridSample(
        texture2d<float> current,
        texture2d<float> previous,
        float2 uv,
        float transitionMix)
    {
        constexpr sampler clampSampler(
            coord::normalized, address::clamp_to_edge, filter::linear);
        float3 color = float3(0.0);
        float2 offsets[4] = {
            float2(-0.07, -0.07), float2(0.07, -0.07),
            float2(-0.07, 0.07), float2(0.07, 0.07)
        };
        for (int index = 0; index < 4; index++) {
            float2 tapUv = clamp(uv + offsets[index], float2(0.02), float2(0.98));
            color += mix(
                previous.sample(clampSampler, tapUv).rgb,
                current.sample(clampSampler, tapUv).rgb,
                transitionMix);
        }
        return color * 0.25;
    }

    fragment float4 hybridFragment(
        QuadOutput input [[stage_in]],
        texture2d<float> current [[texture(0)]],
        texture2d<float> previous [[texture(1)]],
        constant Uniforms &uniforms [[buffer(0)]],
        constant float4 *poolColors [[buffer(1)]])
    {
        const float twoPi = 6.2831853071795864769;
        float aspect = uniforms.viewScale.y / uniforms.viewScale.x;
        float2 uv = (input.uv - 0.5) / uniforms.imageScale + 0.5;
        float2 point = float2(uv.x * aspect, uv.y);

        // Pool homes, sizes, angles, orbits and periods
        // mirror the current background's pools; the
        // sample points are spread over the artwork so
        // no colour is picked larger than its area.
        float2 homes[7] = {
            float2(0.30, 0.85), float2(0.35, 0.20),
            float2(0.90, 0.45), float2(0.80, 0.08),
            float2(0.08, 0.55), float2(0.75, 0.70),
            float2(0.15, 0.95)
        };
        float2 samplePoints[7] = {
            float2(0.18, 0.82), float2(0.72, 0.18),
            float2(0.30, 0.45), float2(0.88, 0.75),
            float2(0.12, 0.25), float2(0.55, 0.88),
            float2(0.45, 0.08)
        };
        float sizes[7] = {
            1.15, 0.95, 1.0, 1.3, 1.2, 0.8, 0.85
        };
        float angles[7] = {
            25.0, -30.0, 40.0, -15.0, 55.0, -45.0, 10.0
        };
        float2 orbits[7] = {
            float2(0.16, 0.07), float2(0.20, 0.09),
            float2(0.14, 0.11), float2(0.18, 0.06),
            float2(0.15, 0.10), float2(0.22, 0.08),
            float2(0.19, 0.05)
        };
        float periods[7] = {
            72.0, 90.0, 63.0, 107.0, 82.0, 58.0, 96.0
        };
        float phases[7] = {
            0.0, 1.7, 3.1, 4.4, 2.3, 5.2, 0.9
        };

        // Pool and base colours are saturated before
        // they mix, and the artwork-average base weighs
        // far less than it did: averaging seven sampled
        // colours over a strong average base washed a
        // colourful cover out to a thin brown (the
        // user's ANTENNA screenshot), the same reason
        // the current background saturates its palette
        // colours before drawing its pools.
        // Variant 4 keeps the current background's
        // colours: poolColors holds its seven pool
        // colours and its base gradient's middle,
        // top and bottom stops (current set first,
        // then the previous track's, crossfaded on
        // the same schedule as the artwork), and no
        // saturation treatment runs on them. The
        // pattern below is the hybrid's either way.
        // The colours must also combine the current
        // background's way, not as a normalised
        // weighted average: averaging let a pool's
        // colour stand pure and deep where its
        // weight won (the user's side-by-side,
        // 2026-12-25: the current background pale
        // grey-pink, this variant deep blue over
        // deep red). The current background lays
        // translucent pools in order over its
        // vertical base gradient, so later pools
        // wash over earlier ones and the base
        // shows through everywhere; variant 4
        // composites exactly that way below, with
        // the hybrid falloff as each pool's alpha.
        bool currentColors = uniforms.variant > 3.5;
        float3 baseMiddle = mix(
            poolColors[17].rgb, poolColors[7].rgb,
            uniforms.transitionMix);
        float3 baseTop = mix(
            poolColors[18].rgb, poolColors[8].rgb,
            uniforms.transitionMix);
        float3 baseBottom = mix(
            poolColors[19].rgb, poolColors[9].rgb,
            uniforms.transitionMix);
        float3 base = currentColors
            ? (input.uv.y < 0.5
                ? mix(baseTop, baseMiddle, input.uv.y * 2.0)
                : mix(baseMiddle, baseBottom,
                      (input.uv.y - 0.5) * 2.0))
            : hybridSaturate(hybridSample(
                current, previous, float2(0.5, 0.5),
                uniforms.transitionMix), 1.35);
        float3 color = base;
        float3 colorSum = base * 0.2;
        float weightSum = 0.2;
        for (int index = 0; index < 7; index++) {
            float drift = twoPi * uniforms.time / periods[index]
                + phases[index];
            float2 center = float2(
                (homes[index].x + orbits[index].x * sin(drift)) * aspect,
                homes[index].y + orbits[index].y * cos(drift * 0.83));
            float breath = 1.0 + 0.10 * sin(
                twoPi * uniforms.time / (periods[index] * 0.6)
                + phases[index]);
            float turn = (angles[index] + 24.0 * sin(
                twoPi * uniforms.time / (periods[index] * 1.4)
                + phases[index])) * 0.017453292519943295;
            float2 delta = point - center;
            float cosine = cos(turn);
            float sine = sin(turn);
            float2 local = float2(
                (cosine * delta.x + sine * delta.y) / 1.45,
                (-sine * delta.x + cosine * delta.y) / 0.85);
            float sigma = 0.34 * sizes[index] * aspect * breath;
            // Squaring the falloff keeps each pool's
            // colour purer near its home instead of
            // averaging every pool everywhere; homes,
            // sizes and orbits are untouched.
            float falloff = exp(
                -dot(local, local) / (2.0 * sigma * sigma));
            float weight = falloff * falloff;
            float3 poolColor;
            if (currentColors) {
                float4 previousColor = poolColors[10 + index];
                float4 currentColor = poolColors[index];
                poolColor = mix(
                    previousColor.rgb, currentColor.rgb,
                    uniforms.transitionMix);
                // A pool the palette has no colour
                // for carries alpha 0 and drops out,
                // the way the current background
                // simply does not draw it. The 0.9 is
                // the current background's main blob
                // alpha at a pool's centre; the
                // hybrid falloff carries it outward,
                // and pools composite in the current
                // background's order over the base
                // gradient, later over earlier.
                float alpha = 0.9 * weight * mix(
                    previousColor.a, currentColor.a,
                    uniforms.transitionMix);
                color = mix(color, poolColor, alpha);
            } else {
                poolColor = hybridSaturate(hybridSample(
                    current, previous, samplePoints[index],
                    uniforms.transitionMix), 1.35);
                colorSum += poolColor * weight;
                weightSum += weight;
            }
        }
        return float4(
            currentColors ? color : colorSum / weightSum,
            1.0);
    }

    // AMLL-style mesh (LyricFlow's own code,
    // following AMLL's processing flow): the mesh
    // itself is static -- its warp is baked into the
    // vertices -- and is stretched past the screen
    // edges by the aspect scale, so the warped
    // colour field always covers the display. All
    // motion is the texture slowly rotating under
    // the mesh in the fragment shader below.
    struct AmllMeshVertex {
        float2 position;
        float2 uv;
    };

    vertex QuadOutput amllMeshVertex(
        uint vertexId [[vertex_id]],
        constant Uniforms &uniforms [[buffer(0)]],
        device const AmllMeshVertex *vertices [[buffer(1)]])
    {
        AmllMeshVertex meshVertex = vertices[vertexId];
        float2 position = meshVertex.position * uniforms.viewScale;
        return makeQuad(position, meshVertex.uv);
    }

    // The artwork texture arrives already shrunk to
    // 32x32, colour-treated and box-blurred on the
    // CPU, so this pass only does AMLL's finish:
    // rotate the sampling window slowly (one turn
    // in about half a minute, mirrored at the edges
    // so it never runs out), zoom it a little with
    // the pulse, crossfade between covers, then the
    // vignette (0.6 at the corners rising to 1.0
    // near the centre) and dither. No saturation
    // cut and no scrim: the treatment already
    // happened on the small canvas.
    fragment float4 amllMeshFragment(
        QuadOutput input [[stage_in]],
        texture2d<float> current [[texture(0)]],
        texture2d<float> previous [[texture(1)]],
        constant Uniforms &uniforms [[buffer(0)]])
    {
        constexpr sampler mirrorSampler(
            coord::normalized, address::mirrored_repeat,
            filter::linear);
        float angle = uniforms.time * 0.2;
        float cosine = cos(angle);
        float sine = sin(angle);
        float2 centered = input.uv - float2(0.2);
        float2 rotated = float2(
            cosine * centered.x - sine * centered.y,
            sine * centered.x + cosine * centered.y);
        float2 sampleUV = rotated / uniforms.imageScale + 0.5;
        float mixAmount = 0.5 - 0.5 * cos(
            3.14159265358979323846
            * clamp(uniforms.transitionMix, 0.0, 1.0));
        float3 color = mix(
            previous.sample(mirrorSampler, sampleUV).rgb,
            current.sample(mirrorSampler, sampleUV).rgb,
            mixAmount);
        float dist = distance(input.uv, float2(0.5));
        float vignette = 1.0 - smoothstep(0.3, 0.8, dist);
        color *= 0.6 + vignette * 0.4;
        float dither = fract(
            52.9829189 * fract(dot(
                input.position.xy,
                float2(0.06711056, 0.00583715)))) - 0.5;
        color += dither * (uniforms.ditherStrength / 255.0);
        return float4(clamp(color, 0.0, 1.0), 1.0);
    }

    // Normalized sigma-42.5 kernel with paired bilinear taps.
    constant float blurCenterWeight = 0.009389731878;
    constant float blurOffsets[77] = {
        1.499792388, 3.499515571, 5.499238755, 7.498961939,
        9.498685124, 11.49840831, 13.498131497, 15.497854684,
        17.497577874, 19.497301064, 21.497024257, 23.496747451,
        25.496470647, 27.496193845, 29.495917046, 31.495640249,
        33.495363455, 35.495086663, 37.494809875, 39.49453309,
        41.494256308, 43.49397953, 45.493702755, 47.493425984,
        49.493149218, 51.492872455, 53.492595697, 55.492318943,
        57.492042195, 59.49176545, 61.491488712, 63.491211978,
        65.490935249, 67.490658527, 69.490381809, 71.490105098,
        73.489828393, 75.489551694, 77.489275002, 79.488998316,
        81.488721637, 83.488444964, 85.488168299, 87.487891641,
        89.487614991, 91.487338348, 93.487061713, 95.486785085,
        97.486508466, 99.486231855, 101.485955253, 103.485678659,
        105.485402074, 107.485125498, 109.484848931, 111.484572373,
        113.484295824, 115.484019286, 117.483742757, 119.483466238,
        121.483189729, 123.482913231, 125.482636742, 127.482360265,
        129.482083798, 131.481807343, 133.481530898, 135.481254465,
        137.480978043, 139.480701633, 141.480425235, 143.480148848,
        145.479872474, 147.479596112, 149.479319763, 151.479043426,
        153.0
    };
    constant float blurWeights[77] = {
        0.0187664737, 0.01871460399, 0.01862159953, 0.01848807512,
        0.01831490985, 0.01810323743, 0.01785443382, 0.01757010239,
        0.01725205665, 0.01690230103, 0.01652300989, 0.01611650499,
        0.01568523193, 0.01523173574, 0.01475863601, 0.01426860189,
        0.01376432738, 0.01324850701, 0.01272381248, 0.01219287029,
        0.0116582408, 0.01112239879, 0.01058771585, 0.01005644461,
        0.00953070502, 0.00901247274, 0.00850356966, 0.0080056566,
        0.00752022811, 0.0070486094, 0.00659195523, 0.00615125069,
        0.0057273138, 0.00532079962, 0.00493220595, 0.0045618802,
        0.0042100274, 0.00387671917, 0.00356190339, 0.00326541439,
        0.00298698364, 0.0027262505, 0.00248277319, 0.00225603955,
        0.00204547767, 0.00185046618, 0.00167034405, 0.00150441998,
        0.0013519811, 0.00121230117, 0.00108464796, 0.00096829001,
        0.00086250273, 0.00076657363, 0.00067980702, 0.00060152792,
        0.00053108534, 0.00046785492, 0.00041124106, 0.00036067838,
        0.0003156328, 0.00027560209, 0.00024011609, 0.0002087365,
        0.00018105641, 0.00015669956, 0.00013531939, 0.00011659788,
        0.0001002443, 0.00008599378, 0.00007360593, 0.00006286326,
        0.00005356972, 0.00004554915, 0.00003864377, 0.00003271276,
        0.00001440207
    };

    static float4 gaussianBlur(
        texture2d<float> source,
        float2 uv,
        float2 direction,
        bool normalizeOutput)
    {
        constexpr sampler zeroBorderSampler(
            coord::normalized, address::clamp_to_zero, filter::linear);
        // Normalize zero-border samples by their accumulated coverage.
        float4 color = source.sample(zeroBorderSampler, uv) * blurCenterWeight;
        for (int index = 0; index < 77; index++) {
            float2 offset = direction * blurOffsets[index];
            color +=
                (source.sample(zeroBorderSampler, uv + offset) +
                 source.sample(zeroBorderSampler, uv - offset)) *
                blurWeights[index];
        }
        if (normalizeOutput) {
            color.rgb /= max(color.a, 1.0 / 65535.0);
            color.a = 1.0;
        }
        return color;
    }

    fragment float4 blurHorizontalFragment(
        QuadOutput input [[stage_in]],
        texture2d<float> source [[texture(0)]],
        constant Uniforms &uniforms [[buffer(0)]])
    {
        float width = float(source.get_width());
        return gaussianBlur(
            source, input.uv, float2(uniforms.blurScale.x / width, 0.0), false);
    }

    fragment float4 blurVerticalFragment(
        QuadOutput input [[stage_in]],
        texture2d<float> source [[texture(0)]],
        constant Uniforms &uniforms [[buffer(0)]])
    {
        float height = float(source.get_height());
        return gaussianBlur(
            source, input.uv, float2(0.0, uniforms.blurScale.y / height), true);
    }

    static float3 applySaturation(float3 color, float saturation)
    {
        // Saturation matrix tuned for the background material.
        float3 redColumn = float3(
            0.2126 + 0.7873 * saturation,
            0.2126 - 0.2126 * saturation,
            0.2126 - 0.2126 * saturation);
        float3 greenColumn = float3(
            0.7152 - 0.7152 * saturation,
            0.7152 + 0.2848 * saturation,
            0.7152 - 0.7152 * saturation);
        float3 blueColumn = float3(
            0.0722 - 0.0722 * saturation,
            0.0722 - 0.0722 * saturation,
            0.0722 + 0.9278 * saturation);
        return
            redColumn * color.r +
            greenColumn * color.g +
            blueColumn * color.b;
    }

    fragment float4 materialFragment(
        QuadOutput input [[stage_in]],
        texture2d<float> source [[texture(0)]],
        constant Uniforms &uniforms [[buffer(0)]])
    {
        constexpr sampler clampSampler(
            coord::normalized, address::clamp_to_edge, filter::linear);
        float4 sampledColor = source.sample(clampSampler, input.uv);
        float3 color = sampledColor.rgb / max(sampledColor.a, 1.0 / 65535.0);

        if (uniforms.variant > 0.5 && uniforms.variant < 1.5) {
            if (uniforms.lyricsMode > 0.5) {
                // Second saturation boost for the lyrics treatment, a 25%
                // black scrim, and separate light/dark branches.
                color = min(
                    applyClassicSaturation(color, 2.0),
                    float3(0.998046875));
                float3 blackMixed = color * 0.75;
                float3 lightAppearance = blackMixed + 0.08;
                float3 darkAppearance = blackMixed * 0.90 + 0.10 - 0.20;
                color = mix(
                    lightAppearance, darkAppearance,
                    uniforms.darkAppearanceMix);
            }
            // Preserve the full black-to-white output range.
            return float4(clamp(color, 0.0, 1.0), 1.0);
        }

        if (uniforms.variant > 3.5) {
            // Current colours, hybrid pattern: the
            // colours arrive already treated the way
            // the current background treats them, so
            // no saturation cut or scrim runs here;
            // the player's own scrim and darkening
            // overlay sit over this exactly as they
            // sit over the current background.
            float dither = fract(
                52.9829189 * fract(dot(
                    input.position.xy,
                    float2(0.06711056, 0.00583715)))) - 0.5;
            color += dither * (uniforms.ditherStrength / 255.0);
            return float4(clamp(color, 0.0, 1.0), 1.0);
        }

        // Reduce saturation before the final composition pass.
        color = applySaturation(color, 1.4);
        color = clamp(color, -0.752941, 1.25098);
        if (uniforms.variant > 1.5) {
            // Hybrid only: the modern treatment's second
            // saturation cut and 0.4 scrim are tuned for
            // the rotating artwork layers and thinned
            // the pool field out (the user's report:
            // the colours are too pale). Keep more of
            // the colour and scrim less; the modern and
            // classic treatments are unchanged.
            color = applySaturation(color, 0.85);
            color = mix(color, float3(0.0), 0.32);
        } else {
            color = applySaturation(color, 0.70);
            color = mix(color, float3(0.0), uniforms.blackScrimAlpha);
        }

        // Half-LSB noise reduces banding when the result is quantized.
        float dither = fract(
            52.9829189 * fract(dot(
                input.position.xy, float2(0.06711056, 0.00583715)))) - 0.5;
        color += dither * (uniforms.ditherStrength / 255.0);

        return float4(clamp(color, 0.07, 0.97), 1.0);
    }
    """
}

/// Port of AppleMusicIosMesh.cs (identical presets in
/// the classic variant): Catmull-Clark subdivision of
/// the preset control grids into pinch-mesh vertices.
enum LyricifyMesh {
    static func resolvePortraitPreset(slot: Int) -> Int {
        switch min(max(slot, 0), 4) {
        case 0: return 0
        case 1: return 1
        case 2, 3: return 2
        default: return 3
        }
    }

    /// Vertices are flat [from.x, from.y, to.x, to.y,
    /// uv.x, uv.y] to match the shader struct.
    static func create(
        presetIndex: Int, isVertical: Bool, subdivisionLevels: Int
    ) -> (vertices: [Float], indices: [UInt16]) {
        let presets = isVertical ? portraitPresets : landscapePresets
        let preset = presets[min(max(presetIndex, 0), presets.count - 1)]
        let controlPointCount = isVertical ? 6 : 9
        var from = toGrid(preset.from, count: controlPointCount)
        var to = toGrid(preset.to, count: controlPointCount)
        for _ in 0..<subdivisionLevels {
            from = subdivide(from)
            to = subdivide(to)
        }
        let rows = from.count
        let columns = from[0].count
        var vertices: [Float] = []
        vertices.reserveCapacity(rows * columns * 6)
        for row in 0..<rows {
            let v = 1 - Float(row) / Float(rows - 1)
            for column in 0..<columns {
                let u = Float(column) / Float(columns - 1)
                let fromPoint: SIMD2<Float> = from[row][column]
                let toPoint: SIMD2<Float> = to[row][column]
                let f: SIMD2<Float> =
                    fromPoint * Float(2) - SIMD2<Float>(1, 1)
                let t: SIMD2<Float> =
                    toPoint * Float(2) - SIMD2<Float>(1, 1)
                vertices.append(contentsOf: [f.x, f.y, t.x, t.y, u, v])
            }
        }
        var indices: [UInt16] = []
        for row in 0..<(rows - 1) {
            for column in 0..<(columns - 1) {
                let bottomLeft = UInt16(row * columns + column)
                let bottomRight = bottomLeft + 1
                let topLeft = bottomLeft + UInt16(columns)
                let topRight = topLeft + 1
                indices.append(contentsOf: [
                    bottomLeft, topLeft, topRight,
                    topRight, bottomRight, bottomLeft,
                ])
            }
        }
        return (vertices, indices)
    }

    private static func toGrid(
        _ points: [SIMD2<Float>], count: Int
    ) -> [[SIMD2<Float>]] {
        (0..<count).map { row in
            (0..<count).map { column in points[row * count + column] }
        }
    }

    // A structured-grid Catmull-Clark step. Boundary
    // corners remain sharp, boundary curves use the
    // cubic 1/8, 6/8, 1/8 rule, and interior points use
    // the standard (F + 2R + P) / 4 update.
    private static func subdivide(
        _ source: [[SIMD2<Float>]]
    ) -> [[SIMD2<Float>]] {
        let rows = source.count
        let columns = source[0].count
        var facePoints = [[SIMD2<Float>]](
            repeating: [SIMD2<Float>](repeating: .zero, count: columns - 1),
            count: rows - 1)
        for row in 0..<(rows - 1) {
            for column in 0..<(columns - 1) {
                let topLeft: SIMD2<Float> = source[row][column]
                let topRight: SIMD2<Float> = source[row][column + 1]
                let bottomLeft: SIMD2<Float> = source[row + 1][column]
                let bottomRight: SIMD2<Float> =
                    source[row + 1][column + 1]
                let cornerSum: SIMD2<Float> =
                    topLeft + topRight + bottomLeft + bottomRight
                facePoints[row][column] = cornerSum / Float(4)
            }
        }
        var result = [[SIMD2<Float>]](
            repeating: [SIMD2<Float>](repeating: .zero, count: columns * 2 - 1),
            count: rows * 2 - 1)
        for row in 0..<rows {
            for column in 0..<columns {
                let boundaryRow = row == 0 || row == rows - 1
                let boundaryColumn = column == 0 || column == columns - 1
                let point: SIMD2<Float> = source[row][column]
                if boundaryRow && boundaryColumn {
                    result[row * 2][column * 2] = point
                } else if boundaryRow {
                    let left: SIMD2<Float> = source[row][column - 1]
                    let right: SIMD2<Float> = source[row][column + 1]
                    let weighted: SIMD2<Float> =
                        left + point * Float(6) + right
                    result[row * 2][column * 2] = weighted / Float(8)
                } else if boundaryColumn {
                    let above: SIMD2<Float> = source[row - 1][column]
                    let below: SIMD2<Float> = source[row + 1][column]
                    let weighted: SIMD2<Float> =
                        above + point * Float(6) + below
                    result[row * 2][column * 2] = weighted / Float(8)
                } else {
                    let faceTopLeft: SIMD2<Float> =
                        facePoints[row - 1][column - 1]
                    let faceTopRight: SIMD2<Float> =
                        facePoints[row - 1][column]
                    let faceBottomLeft: SIMD2<Float> =
                        facePoints[row][column - 1]
                    let faceBottomRight: SIMD2<Float> =
                        facePoints[row][column]
                    let faceSum: SIMD2<Float> = faceTopLeft + faceTopRight
                        + faceBottomLeft + faceBottomRight
                    let faceAverage: SIMD2<Float> = faceSum / Float(4)
                    let above: SIMD2<Float> = source[row - 1][column]
                    let below: SIMD2<Float> = source[row + 1][column]
                    let left: SIMD2<Float> = source[row][column - 1]
                    let right: SIMD2<Float> = source[row][column + 1]
                    let edgeTop: SIMD2<Float> =
                        (point + above) / Float(2)
                    let edgeBottom: SIMD2<Float> =
                        (point + below) / Float(2)
                    let edgeLeft: SIMD2<Float> =
                        (point + left) / Float(2)
                    let edgeRight: SIMD2<Float> =
                        (point + right) / Float(2)
                    let edgeSum: SIMD2<Float> =
                        edgeTop + edgeBottom + edgeLeft + edgeRight
                    let edgeAverage: SIMD2<Float> = edgeSum / Float(4)
                    let weighted: SIMD2<Float> =
                        faceAverage + edgeAverage * Float(2) + point
                    result[row * 2][column * 2] = weighted / Float(4)
                }
            }
        }
        for row in 0..<rows {
            for column in 0..<(columns - 1) {
                let first: SIMD2<Float> = source[row][column]
                let second: SIMD2<Float> = source[row][column + 1]
                if row == 0 || row == rows - 1 {
                    let pairSum: SIMD2<Float> = first + second
                    result[row * 2][column * 2 + 1] = pairSum / Float(2)
                } else {
                    let faceAbove: SIMD2<Float> =
                        facePoints[row - 1][column]
                    let faceBelow: SIMD2<Float> = facePoints[row][column]
                    let quadSum: SIMD2<Float> =
                        first + second + faceAbove + faceBelow
                    result[row * 2][column * 2 + 1] = quadSum / Float(4)
                }
            }
        }
        for row in 0..<(rows - 1) {
            for column in 0..<columns {
                let first: SIMD2<Float> = source[row][column]
                let second: SIMD2<Float> = source[row + 1][column]
                if column == 0 || column == columns - 1 {
                    let pairSum: SIMD2<Float> = first + second
                    result[row * 2 + 1][column * 2] = pairSum / Float(2)
                } else {
                    let faceLeft: SIMD2<Float> =
                        facePoints[row][column - 1]
                    let faceRight: SIMD2<Float> = facePoints[row][column]
                    let quadSum: SIMD2<Float> =
                        first + second + faceLeft + faceRight
                    result[row * 2 + 1][column * 2] = quadSum / Float(4)
                }
            }
        }
        for row in 0..<(rows - 1) {
            for column in 0..<(columns - 1) {
                result[row * 2 + 1][column * 2 + 1] = facePoints[row][column]
            }
        }
        return result
    }

    private struct Preset {
        var from: [SIMD2<Float>]
        var to: [SIMD2<Float>]
    }

    private static var portraitPresets: [Preset] {
        [
            Preset(from: preset0From, to: preset0To),
            Preset(from: preset1From, to: preset1To),
            Preset(from: preset2From, to: preset2To),
            Preset(from: preset3From, to: preset3To),
        ]
    }

    private static var landscapePresets: [Preset] {
        let identity = identityGrid(count: 9)
        return [
            Preset(from: identity, to: landscapePreset0To),
            Preset(from: identity, to: landscapePreset1To),
            Preset(from: identity, to: landscapePreset2To),
            Preset(from: identity, to: landscapePreset3To),
            Preset(from: identity, to: landscapePreset4To),
        ]
    }

    private static func identityGrid(count: Int) -> [SIMD2<Float>] {
        let denominator = Float(count - 1)
        return (0..<count).flatMap { row in
            (0..<count).map { column in
                SIMD2<Float>(Float(column) / denominator, Float(row) / denominator)
            }
        }
    }

    private static let preset0From: [SIMD2<Float>] = [
        SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.4, 0),
        SIMD2(0.6, 0), SIMD2(0.8, 0), SIMD2(1, 0),
        SIMD2(0, 0.2), SIMD2(-0.0933, 0.4), SIMD2(0.4, 0.2),
        SIMD2(0.6, 0.2), SIMD2(0.3653, 0.1335), SIMD2(1, 0.2),
        SIMD2(0, 0.4), SIMD2(0.4232, 0.359), SIMD2(0.3429, 0.5349),
        SIMD2(0.6, 0.4), SIMD2(0.832, 0.4148), SIMD2(1, 0.4),
        SIMD2(0, 0.6), SIMD2(0.2, 0.6), SIMD2(0.2293, 0.7775),
        SIMD2(0.7829, 0.5595), SIMD2(0.6514, 0.7302), SIMD2(1, 0.6),
        SIMD2(0, 0.8), SIMD2(0.2, 0.8), SIMD2(0.28, 0.9195),
        SIMD2(0.4773, 0.8), SIMD2(0.8, 0.8), SIMD2(1, 0.8),
        SIMD2(0, 1), SIMD2(0.6514, 1.1073), SIMD2(0.4, 1),
        SIMD2(1, 1.0317), SIMD2(1, 1.1302), SIMD2(1, 1),
    ]

    private static let preset0To: [SIMD2<Float>] = [
        SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.4, 0),
        SIMD2(0.6, 0), SIMD2(0.8, 0), SIMD2(1, 0),
        SIMD2(0, 0.2), SIMD2(-0.0933, 0.4), SIMD2(0.4, 0.2),
        SIMD2(0.6, 0.2), SIMD2(0.8587, 0.2234), SIMD2(1, 0.2),
        SIMD2(0, 0.4), SIMD2(0.4526, 0.6053), SIMD2(0.3429, 0.5349),
        SIMD2(0.6, 0.4), SIMD2(0.832, 0.4148), SIMD2(1, 0.4),
        SIMD2(0, 0.6), SIMD2(0.2, 0.6), SIMD2(0.2293, 0.7775),
        SIMD2(0.7829, 0.5595), SIMD2(0.6514, 0.7302), SIMD2(1, 0.6),
        SIMD2(0, 0.8), SIMD2(0.2, 0.8), SIMD2(0.28, 0.9195),
        SIMD2(0.4773, 0.8), SIMD2(0.8, 0.8), SIMD2(1, 0.8),
        SIMD2(0, 1), SIMD2(0.6514, 1.1073), SIMD2(0.4, 1),
        SIMD2(1, 1.0317), SIMD2(1, 1.1302), SIMD2(1, 1),
    ]

    private static let preset1From: [SIMD2<Float>] = [
        SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.4, 0),
        SIMD2(0.6, 0), SIMD2(0.8, 0), SIMD2(1, 0),
        SIMD2(0, 0.2), SIMD2(0.3265, 0.3839), SIMD2(0.4, 0.2),
        SIMD2(0.462, 0.3424), SIMD2(0.683, 0.2797), SIMD2(1, 0.2),
        SIMD2(0, 0.4), SIMD2(0.2, 0.4), SIMD2(0.4, 0.4),
        SIMD2(0.6, 0.4903), SIMD2(0.6574, 0.4903), SIMD2(1.1357, 0.4),
        SIMD2(-0.1173, 0.4597), SIMD2(0.3771, 0.4384), SIMD2(0.6415, 0.5947),
        SIMD2(0.8254, 0.6935), SIMD2(0.9334, 0.5862), SIMD2(1, 0.6),
        SIMD2(-0.0437, 0.6533), SIMD2(0.2, 0.6618), SIMD2(0.683, 0.7362),
        SIMD2(0.8139, 0.833), SIMD2(0.9104, 0.8085), SIMD2(1, 0.8),
        SIMD2(0, 1), SIMD2(0.2, 1), SIMD2(0.4, 1),
        SIMD2(0.6, 1), SIMD2(0.8, 1), SIMD2(1, 1),
    ]

    private static let preset1To: [SIMD2<Float>] = [
        SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.4, 0),
        SIMD2(0.6, 0), SIMD2(0.8, 0), SIMD2(1, 0),
        SIMD2(0, 0.2), SIMD2(0.2437, 0.4392), SIMD2(0.4, 0.2),
        SIMD2(0.462, 0.3424), SIMD2(0.683, 0.2797), SIMD2(1, 0.2),
        SIMD2(0, 0.4), SIMD2(0.1494, 0.4787), SIMD2(0.4, 0.5063),
        SIMD2(0.6966, 0.516), SIMD2(0.8139, 0.4478), SIMD2(1.1357, 0.4),
        SIMD2(-0.1173, 0.4597), SIMD2(0.2437, 0.6085), SIMD2(0.6414, 0.5756),
        SIMD2(0.8254, 0.6935), SIMD2(0.9334, 0.5862), SIMD2(1, 0.6),
        SIMD2(-0.0437, 0.6533), SIMD2(0.2, 0.6618), SIMD2(0.683, 0.7362),
        SIMD2(0.8139, 0.833), SIMD2(0.9104, 0.8085), SIMD2(1, 0.8),
        SIMD2(0, 1), SIMD2(0.2, 1), SIMD2(0.4, 1),
        SIMD2(0.6, 1), SIMD2(0.8, 1), SIMD2(1, 1),
    ]

    private static let preset2From: [SIMD2<Float>] = [
        SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.4, 0),
        SIMD2(0.7465, -0.0935), SIMD2(0.9702, -0.0872), SIMD2(1.5935, -0.0308),
        SIMD2(-0.1675, 0.2878), SIMD2(0.7185, 0.3087), SIMD2(0.5952, 0.0728),
        SIMD2(0.7823, 0.0815), SIMD2(0.9318, 0.301), SIMD2(1.1369, 0.3756),
        SIMD2(0, 0.4), SIMD2(0.3295, 0.4607), SIMD2(0.7823, 0.3087),
        SIMD2(0.7465, 0.365), SIMD2(0.9514, 0.4305), SIMD2(1.1514, 0.4424),
        SIMD2(0, 0.6), SIMD2(0.2, 0.6), SIMD2(0.3295, 0.4424),
        SIMD2(0.5703, 0.5), SIMD2(0.7887, 0.4847), SIMD2(1, 0.6),
        SIMD2(0, 0.8), SIMD2(0.2414, 0.7926), SIMD2(0.0418, 0.7303),
        SIMD2(0.5952, 0.4688), SIMD2(0.9433, 0.6929), SIMD2(1, 0.8),
        SIMD2(0, 1), SIMD2(0.2, 1), SIMD2(0.4, 1),
        SIMD2(0.6, 1), SIMD2(0.8, 1), SIMD2(1, 1),
    ]

    private static let preset2To: [SIMD2<Float>] = [
        SIMD2(0, 0), SIMD2(0.2, 0), SIMD2(0.4, 0),
        SIMD2(0.7465, -0.0935), SIMD2(0.9702, -0.0872), SIMD2(1.5935, -0.0308),
        SIMD2(-0.1675, 0.2878), SIMD2(0.5414, 0.2825), SIMD2(0.5952, 0.0728),
        SIMD2(0.7823, 0.0815), SIMD2(0.9318, 0.301), SIMD2(1.1369, 0.3756),
        SIMD2(0, 0.4), SIMD2(0.2881, 0.4479), SIMD2(0.7823, 0.3087),
        SIMD2(0.8363, 0.3661), SIMD2(0.9514, 0.4305), SIMD2(1.1514, 0.4424),
        SIMD2(0, 0.6), SIMD2(0.177, 0.6), SIMD2(0.4, 0.4775),
        SIMD2(0.5703, 0.5), SIMD2(0.7887, 0.4847), SIMD2(1, 0.6),
        SIMD2(0, 0.8), SIMD2(0.2414, 0.7926), SIMD2(0.1499, 0.7324),
        SIMD2(0.5952, 0.5623), SIMD2(0.9433, 0.6929), SIMD2(1, 0.8),
        SIMD2(0, 1), SIMD2(0.2, 1), SIMD2(0.4, 1),
        SIMD2(0.6, 1), SIMD2(0.8, 1), SIMD2(1, 1),
    ]

    private static let preset3From: [SIMD2<Float>] = [
        SIMD2(-0.2351, -0.0967), SIMD2(0.2135, -0.1414), SIMD2(0.9221, -0.0908),
        SIMD2(0.9221, -0.0685), SIMD2(1.3027, 0.0253), SIMD2(1.2351, 0.1786),
        SIMD2(-0.3768, 0.1851), SIMD2(0.2, 0.2), SIMD2(0.6615, 0.3146),
        SIMD2(0.9543, 0), SIMD2(0.6969, 0.1911), SIMD2(1, 0.2),
        SIMD2(0, 0.4), SIMD2(0.2, 0.4), SIMD2(0.0776, 0.2318),
        SIMD2(0.6, 0.4), SIMD2(0.6615, 0.3851), SIMD2(1, 0.4),
        SIMD2(0, 0.6), SIMD2(0.1291, 0.6), SIMD2(0.4, 0.6),
        SIMD2(0.4, 0.4304), SIMD2(0.4264, 0.5792), SIMD2(1.2029, 0.8188),
        SIMD2(-0.1192, 1), SIMD2(0.6, 0.8), SIMD2(0.4264, 0.8104),
        SIMD2(0.6, 0.8), SIMD2(0.8, 0.8), SIMD2(1, 0.8),
        SIMD2(0, 1), SIMD2(0.0776, 1.0283), SIMD2(0.4, 1),
        SIMD2(0.6, 1), SIMD2(0.8, 1), SIMD2(1.1868, 1.0283),
    ]

    private static let preset3To: [SIMD2<Float>] = [
        SIMD2(-0.2351, -0.0967), SIMD2(0.2135, -0.1414), SIMD2(0.9221, -0.0908),
        SIMD2(0.9221, -0.0685), SIMD2(1.3027, 0.0253), SIMD2(1.2351, 0.1786),
        SIMD2(-0.3768, 0.1851), SIMD2(0.1839, 0.2), SIMD2(0.7034, 0.2952),
        SIMD2(0.9543, 0), SIMD2(0.7775, 0.3339), SIMD2(1, 0.2),
        SIMD2(0, 0.4), SIMD2(0.0357, 0.5369), SIMD2(0.0776, 0.2318),
        SIMD2(0.6, 0.4), SIMD2(0.6615, 0.3851), SIMD2(1, 0.4),
        SIMD2(0, 0.6), SIMD2(0.2, 0.6878), SIMD2(0.4, 0.6),
        SIMD2(0.5, 0.5896), SIMD2(0.6454, 0.6878), SIMD2(1.2029, 0.8188),
        SIMD2(-0.1192, 1), SIMD2(0.6193, 0.9027), SIMD2(0.4264, 0.8104),
        SIMD2(0.6, 0.8), SIMD2(0.8, 0.8), SIMD2(1, 0.8),
        SIMD2(0, 1), SIMD2(0.0776, 1.0283), SIMD2(0.4, 1),
        SIMD2(0.6, 1), SIMD2(0.8, 1), SIMD2(1.1868, 1.0283),
    ]

    private static let landscapePreset0To: [SIMD2<Float>] = [
        SIMD2(-0.2292, -0.0529), SIMD2(-0.0402, -0.127), SIMD2(0.1116, -0.3122),
        SIMD2(0.0923, -0.336), SIMD2(1.1205, -0.164), SIMD2(1.0089, -0.0635),
        SIMD2(1.1205, -0.0529), SIMD2(1.1116, -0.0899), SIMD2(1.1979, -0.0741),
        SIMD2(-0.2202, 0.2685), SIMD2(0.0238, 0.1435), SIMD2(0.0997, 0.0933),
        SIMD2(0.0774, 0.1091), SIMD2(0.75, 0.0933), SIMD2(0.7738, 0.1091),
        SIMD2(0.7991, 0.1435), SIMD2(1.2798, 0.088), SIMD2(1.1801, 0.1435),
        SIMD2(-0.1667, 0.3611), SIMD2(0.0432, 0.25), SIMD2(0.1116, 0.25),
        SIMD2(0.0923, 0.2791), SIMD2(0.5387, 0.2791), SIMD2(0.5908, 0.3161),
        SIMD2(0.625, 0.3161), SIMD2(0.9896, 0.2791), SIMD2(1.0893, 0.2341),
        SIMD2(-0.1176, 0.4544), SIMD2(0.0625, 0.3909), SIMD2(0.1503, 0.4418),
        SIMD2(0.1637, 0.4306), SIMD2(0.4836, 0.3909), SIMD2(0.6161, 0.4544),
        SIMD2(0.6458, 0.4544), SIMD2(0.7411, 0.3909), SIMD2(1.064, 0.338),
        SIMD2(-0.0625, 0.5344), SIMD2(0.0997, 0.5159), SIMD2(0.2664, 0.5721),
        SIMD2(0.2589, 0.5721), SIMD2(0.4836, 0.5344), SIMD2(0.7113, 0.5344),
        SIMD2(0.7411, 0.5344), SIMD2(0.7991, 0.5159), SIMD2(1.0461, 0.5),
        SIMD2(-0.0402, 0.6574), SIMD2(0.375, 0.713), SIMD2(0.3929, 0.6574),
        SIMD2(0.375, 0.625), SIMD2(0.5, 0.6038), SIMD2(0.7991, 0.5721),
        SIMD2(0.808, 0.625), SIMD2(0.875, 0.625), SIMD2(1.0461, 0.6435),
        SIMD2(-0.0298, 0.7685), SIMD2(0.3586, 0.9041), SIMD2(0.4063, 0.8003),
        SIMD2(0.4568, 0.75), SIMD2(0.625, 0.6574), SIMD2(0.8616, 0.67),
        SIMD2(0.8408, 0.713), SIMD2(0.8943, 0.7288), SIMD2(1.1265, 0.8214),
        SIMD2(-0.0402, 0.9041), SIMD2(0.2589, 1.0152), SIMD2(0.4747, 0.9676),
        SIMD2(0.4568, 0.8882), SIMD2(0.7411, 0.8538), SIMD2(0.8616, 0.8538),
        SIMD2(0.8408, 0.875), SIMD2(0.9211, 0.9438), SIMD2(1.1116, 0.9676),
        SIMD2(-0.0625, 1.0979), SIMD2(0.0238, 1.2196), SIMD2(0.3304, 1.0688),
        SIMD2(0.375, 1), SIMD2(0.7887, 1.0556), SIMD2(0.8408, 1.0556),
        SIMD2(0.875, 1.0688), SIMD2(0.9435, 1.0688), SIMD2(1.0893, 1.2196),
    ]

    private static let landscapePreset1To: [SIMD2<Float>] = [
        SIMD2(-0.1726, -0.1984), SIMD2(0.0551, -0.2593), SIMD2(0.2158, -0.2593),
        SIMD2(0.3839, -0.1984), SIMD2(0.5119, -0.1984), SIMD2(0.6473, -0.1243),
        SIMD2(0.744, -0.2698), SIMD2(1.0179, -0.4259), SIMD2(1.2515, -0.2698),
        SIMD2(0, 0.0562), SIMD2(0.125, 0.1971), SIMD2(0.2381, 0.2679),
        SIMD2(0.375, 0.2917), SIMD2(0.5, 0.2202), SIMD2(0.625, 0.125),
        SIMD2(0.8467, -0.1111), SIMD2(1, -0.1528), SIMD2(1.1042, 0.0146),
        SIMD2(-0.0193, 0.0357), SIMD2(0.125, 0.1766), SIMD2(0.25, 0.25),
        SIMD2(0.375, 0.3082), SIMD2(0.5, 0.25), SIMD2(0.625, 0.1766),
        SIMD2(0.7887, 0.0146), SIMD2(0.9598, -0.0648), SIMD2(1.0551, -0.0172),
        SIMD2(0, 0.3353), SIMD2(0.125, 0.3896), SIMD2(0.2167, 0.3444),
        SIMD2(0.375, 0.3231), SIMD2(0.5119, 0.3772), SIMD2(0.625, 0.3353),
        SIMD2(0.7768, 0.1025), SIMD2(0.9464, 0.0562), SIMD2(1.0685, 0.1647),
        SIMD2(-0.0521, 0.5192), SIMD2(0.125, 0.4471), SIMD2(0.2229, 0.3824),
        SIMD2(0.375, 0.3444), SIMD2(0.5119, 0.3933), SIMD2(0.6577, 0.4353),
        SIMD2(0.75, 0.4677), SIMD2(0.8601, 0.4353), SIMD2(1.1473, 0.2345),
        SIMD2(-0.0402, 0.6442), SIMD2(0.125, 0.5192), SIMD2(0.2277, 0.4),
        SIMD2(0.375, 0.3664), SIMD2(0.5119, 0.4074), SIMD2(0.6577, 0.4677),
        SIMD2(0.75, 0.5), SIMD2(0.8527, 0.4471), SIMD2(1.128, 0.2345),
        SIMD2(-0.0253, 0.7718), SIMD2(0.1116, 0.5675), SIMD2(0.2339, 0.4353),
        SIMD2(0.3708, 0.4219), SIMD2(0.5148, 0.4353), SIMD2(0.6726, 0.5),
        SIMD2(0.7649, 0.578), SIMD2(0.8601, 0.5357), SIMD2(1.1622, 0.3082),
        SIMD2(-0.0253, 0.9041), SIMD2(0.0982, 0.7718), SIMD2(0.2381, 0.6872),
        SIMD2(0.375, 0.6442), SIMD2(0.5119, 0.6442), SIMD2(0.6577, 0.6872),
        SIMD2(0.8229, 0.7348), SIMD2(0.875, 0.875), SIMD2(1.2411, 1.1343),
        SIMD2(-0.0521, 1.1005), SIMD2(0.0982, 1.0556), SIMD2(0.2277, 1.0556),
        SIMD2(0.3557, 1.0556), SIMD2(0.5, 1.1587), SIMD2(0.625, 1.1799),
        SIMD2(0.7649, 1.3677), SIMD2(0.8958, 1.4841), SIMD2(1.0685, 1.3519),
    ]

    private static let landscapePreset2To: [SIMD2<Float>] = [
        SIMD2(-0.064, -0.1323), SIMD2(0.0893, -0.1614), SIMD2(0.25, -0.0608),
        SIMD2(0.5729, -0.1614), SIMD2(0.6771, -0.1614), SIMD2(0.7292, -0.1614),
        SIMD2(0.7634, -0.1217), SIMD2(0.875, -0.0608), SIMD2(1.0164, -0.0423),
        SIMD2(-0.0714, 0.1091), SIMD2(0.2054, 0.0985), SIMD2(0.2292, 0.1091),
        SIMD2(0.375, 0.125), SIMD2(0.5357, 0.2077), SIMD2(0.6131, 0.25),
        SIMD2(0.6458, 0.125), SIMD2(0.75, -0.0284), SIMD2(1.0164, 0.1091),
        SIMD2(-0.0565, 0.25), SIMD2(0.1696, 0.2077), SIMD2(0.1771, 0.2262),
        SIMD2(0.2143, 0.2262), SIMD2(0.375, 0.1759), SIMD2(0.625, 0.2937),
        SIMD2(0.6369, 0.3161), SIMD2(0.6652, 0.2262), SIMD2(1.0104, 0.2262),
        SIMD2(-0.0565, 0.375), SIMD2(0.0997, 0.375), SIMD2(0.125, 0.375),
        SIMD2(0.1771, 0.3882), SIMD2(0.3616, 0.2077), SIMD2(0.6131, 0.3406),
        SIMD2(0.6548, 0.3406), SIMD2(0.7068, 0.375), SIMD2(1.0313, 0.3538),
        SIMD2(-0.1429, 0.6058), SIMD2(0.1414, 0.5), SIMD2(0.1563, 0.5),
        SIMD2(0.1949, 0.5), SIMD2(0.5193, 0.2937), SIMD2(0.6964, 0.4517),
        SIMD2(0.7158, 0.4517), SIMD2(0.7902, 0.4841), SIMD2(1.0461, 0.4841),
        SIMD2(-0.0714, 0.6753), SIMD2(0.2054, 0.625), SIMD2(0.2054, 0.625),
        SIMD2(0.2292, 0.625), SIMD2(0.6131, 0.375), SIMD2(0.7158, 0.5298),
        SIMD2(0.7634, 0.5456), SIMD2(0.8557, 0.625), SIMD2(1.0789, 0.625),
        SIMD2(-0.0565, 0.8108), SIMD2(0.2143, 0.75), SIMD2(0.2292, 0.75),
        SIMD2(0.25, 0.7315), SIMD2(0.6652, 0.6865), SIMD2(0.7634, 0.6462),
        SIMD2(0.8095, 0.7077), SIMD2(0.8914, 0.75), SIMD2(1.0923, 0.75),
        SIMD2(-0.0565, 0.9306), SIMD2(0.2054, 0.9067), SIMD2(0.2054, 0.9306),
        SIMD2(0.2292, 0.9411), SIMD2(0.625, 0.875), SIMD2(0.7634, 0.7718),
        SIMD2(0.8557, 0.8108), SIMD2(0.939, 0.8538), SIMD2(1.0789, 0.9306),
        SIMD2(0, 1), SIMD2(-0.0714, 1.2169), SIMD2(0.125, 1.4021),
        SIMD2(0.25, 1.0794), SIMD2(0.625, 1.0794), SIMD2(0.7902, 1.0794),
        SIMD2(0.875, 1.0794), SIMD2(0.9509, 1.0582), SIMD2(1.0104, 1.0794),
    ]

    private static let landscapePreset3To: [SIMD2<Float>] = [
        SIMD2(-0.2292, -0.3968), SIMD2(0.0699, -0.3439), SIMD2(0.2217, -0.1799),
        SIMD2(0.3512, -0.1376), SIMD2(0.6533, -0.2407), SIMD2(0.6845, -0.164),
        SIMD2(0.7753, -0.3148), SIMD2(0.9494, -0.3677), SIMD2(1.381, -0.5476),
        SIMD2(-0.1711, 0.0827), SIMD2(-0.0387, -0.1263), SIMD2(0.25, 0.125),
        SIMD2(0.2887, 0.125), SIMD2(0.5, 0.125), SIMD2(0.5565, 0.125),
        SIMD2(0.7827, -0.0787), SIMD2(0.9182, -0.1799), SIMD2(1.2039, -0.0628),
        SIMD2(-0.1057, 0.2209), SIMD2(0.0268, 0.1918), SIMD2(0.25, 0.25),
        SIMD2(0.2679, 0.2844), SIMD2(0.2887, 0.2685), SIMD2(0.3958, 0.2844),
        SIMD2(0.6771, 0.125), SIMD2(0.9702, 0.0542), SIMD2(1.2113, 0.1091),
        SIMD2(-0.1176, 0.2983), SIMD2(0.1101, 0.33), SIMD2(0.25, 0.42),
        SIMD2(0.317, 0.42), SIMD2(0.3571, 0.42), SIMD2(0.3958, 0.42),
        SIMD2(0.6369, 0.2983), SIMD2(0.9107, 0.2844), SIMD2(1.2113, 0.33),
        SIMD2(-0.1533, 0.375), SIMD2(0.1533, 0.375), SIMD2(0.2292, 0.42),
        SIMD2(0.375, 0.5), SIMD2(0.4301, 0.5377), SIMD2(0.4583, 0.5377),
        SIMD2(0.6845, 0.4735), SIMD2(0.811, 0.4735), SIMD2(1.1369, 0.463),
        SIMD2(-0.0938, 0.5728), SIMD2(0.1533, 0.4054), SIMD2(0.3363, 0.5),
        SIMD2(0.4167, 0.5377), SIMD2(0.5, 0.625), SIMD2(0.5476, 0.6991),
        SIMD2(0.7887, 0.6118), SIMD2(0.8378, 0.588), SIMD2(1.1563, 0.5608),
        SIMD2(-0.0789, 0.75), SIMD2(0.25, 0.5608), SIMD2(0.3958, 0.5608),
        SIMD2(0.4732, 0.625), SIMD2(0.5402, 0.75), SIMD2(0.5967, 0.7976),
        SIMD2(0.8839, 0.7361), SIMD2(0.8839, 0.7811), SIMD2(1.1563, 0.6389),
        SIMD2(-0.1057, 0.9226), SIMD2(0.125, 0.875), SIMD2(0.2976, 0.875),
        SIMD2(0.4464, 0.8882), SIMD2(0.5908, 0.9041), SIMD2(0.625, 0.875),
        SIMD2(0.9702, 0.9041), SIMD2(1.0268, 1), SIMD2(1.1726, 1.0443),
        SIMD2(-0.0387, 1.1138), SIMD2(0.0878, 1.1349), SIMD2(0.2292, 1.1138),
        SIMD2(0.4301, 1.1852), SIMD2(0.625, 1.2804), SIMD2(0.625, 1.3254),
        SIMD2(1.0372, 1.2328), SIMD2(0.9568, 1.2328), SIMD2(1.0938, 1.2328),
    ]

    private static let landscapePreset4To: [SIMD2<Float>] = [
        SIMD2(-0.0952, -0.1561), SIMD2(0.0997, -0.1561), SIMD2(0.2396, -0.0847),
        SIMD2(0.3586, -0.0608), SIMD2(0.4926, -0.0608), SIMD2(0.6086, -0.1561),
        SIMD2(0.7426, -0.1772), SIMD2(0.8616, -0.1561), SIMD2(1.064, -0.2275),
        SIMD2(-0.0521, 0.0933), SIMD2(-0.0521, 0.3062), SIMD2(0.2708, 0.375),
        SIMD2(0.375, 0.3485), SIMD2(0.4926, 0.3062), SIMD2(0.625, 0.2335),
        SIMD2(0.75, 0.125), SIMD2(0.875, -0.0337), SIMD2(1.064, -0.1772),
        SIMD2(-0.125, 0.3611), SIMD2(0.0789, 0.5), SIMD2(0.2827, 0.4147),
        SIMD2(0.3824, 0.375), SIMD2(0.4926, 0.33), SIMD2(0.625, 0.25),
        SIMD2(0.75, 0.1812), SIMD2(0.8988, 0.0146), SIMD2(1.0804, -0.123),
        SIMD2(-0.0952, 0.5119), SIMD2(0.1518, 0.5344), SIMD2(0.2827, 0.4683),
        SIMD2(0.3824, 0.4147), SIMD2(0.4926, 0.375), SIMD2(0.625, 0.2851),
        SIMD2(0.7589, 0.2163), SIMD2(0.8988, 0.2335), SIMD2(1.119, 0.4147),
        SIMD2(-0.0521, 0.625), SIMD2(0.2827, 0.5344), SIMD2(0.2961, 0.5985),
        SIMD2(0.3646, 0.5119), SIMD2(0.4926, 0.3995), SIMD2(0.6324, 0.3062),
        SIMD2(0.7589, 0.2619), SIMD2(0.9286, 0.3062), SIMD2(1.1071, 0.4683),
        SIMD2(-0.1399, 0.6938), SIMD2(0.2902, 0.5721), SIMD2(0.2604, 0.6759),
        SIMD2(0.3586, 0.5344), SIMD2(0.5, 0.4286), SIMD2(0.6414, 0.33),
        SIMD2(0.8006, 0.3062), SIMD2(0.9673, 0.375), SIMD2(1.119, 0.5985),
        SIMD2(-0.0521, 0.7897), SIMD2(0.192, 0.8294), SIMD2(0.25, 0.75),
        SIMD2(0.2708, 0.6759), SIMD2(0.5, 0.5119), SIMD2(0.7738, 0.5589),
        SIMD2(0.8988, 0.7315), SIMD2(0.9286, 0.713), SIMD2(1.119, 0.75),
        SIMD2(-0.0685, 0.9438), SIMD2(0.1518, 0.9438), SIMD2(0.1979, 0.875),
        SIMD2(0.25, 0.957), SIMD2(0.5, 0.7718), SIMD2(0.7738, 0.7315),
        SIMD2(0.936, 0.9755), SIMD2(1, 1.0205), SIMD2(1.1726, 0.957),
        SIMD2(-0.0283, 1.0873), SIMD2(0.0997, 1.1561), SIMD2(0.125, 1.1799),
        SIMD2(0.2604, 1.1243), SIMD2(0.4926, 1.0688), SIMD2(0.8006, 1.0873),
        SIMD2(0.9167, 1.1376), SIMD2(1.0313, 1.2698), SIMD2(1.1548, 1.3228),
    ]
}
