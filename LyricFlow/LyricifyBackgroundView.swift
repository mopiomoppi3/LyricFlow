//
//  LyricifyBackgroundView.swift
//  LyricFlow
//
//  Ported from Lyricify Backgrounds
//  (https://github.com/WXRIW/Lyricify-Backgrounds),
//  "Apple Music Inspired - iOS" background, ordinary
//  (non-lyrics) mode: three slowly rotating artwork
//  layers, a wide separable Gaussian blur, and the
//  saturation/scrim material treatment. The HLSL
//  shader (AppleMusicIosBackground.hlsl) is translated
//  to Metal Shading Language and the pass order and
//  default parameters follow the WinUI renderer
//  (AppleMusicIosRenderer.cs). The pinch mesh is not
//  ported: in the original it belongs to lyrics mode
//  only, and LyricFlow keeps its own lyrics-mode
//  background.
//
//  Copyright (c) the Lyricify Backgrounds contributors.
//  Licensed under the Apache License, Version 2.0.
//  You may obtain a copy of the License at
//  http://www.apache.org/licenses/LICENSE-2.0
//

import SwiftUI
import MetalKit
import QuartzCore

/// The Lyricify ordinary-mode background, drawn with
/// Metal over whatever is behind it. If Metal or the
/// shader is unavailable the view stays transparent
/// and the existing gradient background shows through.
struct LyricifyBackgroundView: UIViewRepresentable {
    var image: UIImage
    var trackId: String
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
        view.isOpaque = false
        view.backgroundColor = .clear
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        context.coordinator.update(image: image, trackId: trackId, paused: paused)
        view.isPaused = paused
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.update(image: image, trackId: trackId, paused: paused)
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

    private var currentArtwork: MTLTexture?
    private var previousArtwork: MTLTexture?
    private var lastImage: UIImage?
    private var lastTrackId: String?
    private var transitionStart: Double = 0
    private var hasArtwork = false

    private var paused = false
    private var animationTime: Double = 0
    private var lastTimestamp: Double = 0

    private var rotationSurface: MTLTexture?
    private var horizontalBlurSurface: MTLTexture?
    private var verticalBlurSurface: MTLTexture?
    private var surfaceWidth = 0
    private var surfaceHeight = 0

    // Defaults from AppleMusicIosRenderer.cs /
    // AppleMusicIosBackgroundSettings: rotation scale
    // 1, blur scale 1, ordinary blur sigma 80, kernel
    // sigma 42.5, blur surfaces downsampled by
    // 4 * max(1, 80 / 42.5), dark-appearance black
    // scrim 0.4, dither strength 1, artwork crossfade
    // 0.5s. The bass pulse only feeds the lyrics-mode
    // image scale in the original (ordinary mode uses
    // a scale of 1), so it is not part of this port.
    private static let ordinaryBlurSigma: Float = 80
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

    func update(image: UIImage, trackId: String, paused: Bool) {
        self.paused = paused
        guard let device else { return }
        let imageChanged = lastImage !== image
        let trackChanged = lastTrackId != trackId
        guard imageChanged || trackChanged else { return }
        lastImage = image
        lastTrackId = trackId
        guard let texture = Self.makeTexture(image: image, device: device) else {
            return
        }
        if hasArtwork {
            previousArtwork = currentArtwork
            transitionStart = animationTime
        } else {
            previousArtwork = texture
            hasArtwork = true
        }
        currentArtwork = texture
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

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        // Surfaces are (re)created lazily in draw from
        // the drawable size.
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

        let aspect = Float(outputWidth) / Float(outputHeight)
        let viewScale = aspect >= 1
            ? SIMD2<Float>(1, aspect)
            : SIMD2<Float>(1 / aspect, 1)
        // Same blur-scale conversion as the original:
        // sigma * downsample, mapped through the
        // downsampled surface size over the output size.
        let targetSigma = Self.ordinaryBlurSigma * Self.blurSurfaceDownsample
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
        var uniforms = Uniforms(
            time: Float(animationTime),
            transitionMix: transitionMix,
            viewScale: viewScale,
            blackScrimAlpha: Self.blackScrimAlpha,
            ditherStrength: 1,
            blurScale: blurScale,
            imageScale: 1,
            rotationScale: 1)

        guard let commandBuffer = queue.makeCommandBuffer() else { return }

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

        // Material pass to the drawable.
        outputDescriptor.colorAttachments[0].loadAction = .clear
        outputDescriptor.colorAttachments[0].clearColor =
            MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        if let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: outputDescriptor) {
            encoder.setRenderPipelineState(pipelines.material)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
            encoder.setFragmentTexture(verticalBlurSurface, index: 0)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 6)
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
        clear: Bool = true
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
        encoder.drawPrimitives(
            type: .triangle, vertexStart: 0, vertexCount: 6, instanceCount: instanceCount)
        encoder.endEncoding()
    }

    private func ensureSurfaces(device: MTLDevice, outputWidth: Int, outputHeight: Int) {
        let maximumKernelScale = max(
            1, Self.ordinaryBlurSigma / Self.gaussianKernelSigma)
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

    private struct Uniforms {
        var time: Float
        var transitionMix: Float
        var viewScale: SIMD2<Float>
        var blackScrimAlpha: Float
        var ditherStrength: Float
        var blurScale: SIMD2<Float>
        var imageScale: Float
        var rotationScale: Float
    }

    private struct Pipelines {
        var artworkFill: MTLRenderPipelineState
        var rotation: MTLRenderPipelineState
        var blurHorizontal: MTLRenderPipelineState
        var blurVertical: MTLRenderPipelineState
        var material: MTLRenderPipelineState

        private static var cached: Pipelines?
        private static var cacheFailed = false

        static func shared(device: MTLDevice) -> Pipelines? {
            if let cached { return cached }
            if cacheFailed { return nil }
            guard let library = try? device.makeLibrary(
                source: shaderSource, options: nil)
            else {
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
                material: material)
            cached = pipelines
            return pipelines
        }
    }

    // Translated from AppleMusicIosBackground.hlsl
    // (ordinary-mode entry points: ArtworkFillVertex,
    // RotationVertex/RotationPixel, BlurHorizontalPixel,
    // BlurVerticalPixel, OrdinaryMaterialPixel).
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

    static float2 modelTranslation(uint instanceId) {
        if (instanceId == 1) {
            return float2(-0.25, 0.15);
        }
        if (instanceId == 2) {
            return float2(0.7, 0.7);
        }
        return float2(0.0, 0.0);
    }

    static float modelScale(uint instanceId) {
        // Use one dominant layer and two smaller supporting layers.
        if (instanceId == 0) {
            return 1.4;
        }
        return 0.7;
    }

    static float rotationTimeScale(uint instanceId) {
        // Distinct periods keep the three layers from moving in lockstep.
        if (instanceId == 1) {
            return 70.0;
        }
        if (instanceId == 2) {
            return 90.0;
        }
        return 120.0;
    }

    vertex QuadOutput rotationVertex(
        uint vertexId [[vertex_id]],
        uint instanceId [[instance_id]],
        constant Uniforms &uniforms [[buffer(0)]])
    {
        const float twoPi = 6.2831853071795864769;
        float angle = uniforms.time * uniforms.rotationScale * twoPi /
            rotationTimeScale(instanceId);

        // Apply one local rotation per model. The third model inherits the
        // first model's rotation while the second remains independent. The
        // model scale precedes translation, and the view aspect transform
        // precedes the parent rotation.
        float2 position = quadPosition(vertexId);
        float2 uv = float2(position.x * 0.5 + 0.5, 0.5 - position.y * 0.5);
        position = rotateCounterClockwise(position, angle);
        position *= modelScale(instanceId);
        position += modelTranslation(instanceId);
        position *= uniforms.viewScale;
        if (instanceId == 2) {
            float parentAngle = uniforms.time * uniforms.rotationScale * twoPi /
                rotationTimeScale(0);
            position = rotateCounterClockwise(position, parentAngle);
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
        return float4(color, 1.0);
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

    static float3 applyTreatedMaterial(float3 color, float blackScrimAlpha)
    {
        // Reduce saturation before the final composition pass.
        color = applySaturation(color, 1.4);
        color = clamp(color, -0.752941, 1.25098);
        color = applySaturation(color, 0.70);
        return mix(color, float3(0.0), blackScrimAlpha);
    }

    fragment float4 materialFragment(
        QuadOutput input [[stage_in]],
        texture2d<float> source [[texture(0)]],
        constant Uniforms &uniforms [[buffer(0)]])
    {
        constexpr sampler clampSampler(
            coord::normalized, address::clamp_to_edge, filter::linear);
        float4 sample = source.sample(clampSampler, input.uv);
        float3 color = sample.rgb / max(sample.a, 1.0 / 65535.0);
        color = applyTreatedMaterial(color, uniforms.blackScrimAlpha);

        // Half-LSB noise reduces banding when the result is quantized.
        float dither = fract(
            52.9829189 * fract(dot(
                input.position.xy, float2(0.06711056, 0.00583715)))) - 0.5;
        color += dither * (uniforms.ditherStrength / 255.0);

        return float4(clamp(color, 0.07, 0.97), 1.0);
    }
    """
}
