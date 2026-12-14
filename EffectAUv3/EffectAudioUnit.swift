import AudioToolbox
import AVFoundation
import CoreAudioKit

/// Phase 1: stereo pass-through effect. The VST3 bridge replaces the render body in Phase 5.
public final class EffectAudioUnit: AUAudioUnit {
    private var inputBus: AUAudioUnitBus!
    private var outputBus: AUAudioUnitBus!
    private var inputBusArray: AUAudioUnitBusArray!
    private var outputBusArray: AUAudioUnitBusArray!
    private var pullBuffer: AVAudioPCMBuffer?

    public override init(componentDescription: AudioComponentDescription,
                         options: AudioComponentInstantiationOptions = []) throws {
        try super.init(componentDescription: componentDescription, options: options)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2) else {
            throw NSError(domain: NSOSStatusErrorDomain,
                          code: Int(kAudioUnitErr_FormatNotSupported), userInfo: nil)
        }
        inputBus = try AUAudioUnitBus(format: format)
        outputBus = try AUAudioUnitBus(format: format)
        inputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [inputBus])
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outputBus])
        maximumFramesToRender = 4096
    }

    public override var inputBusses: AUAudioUnitBusArray { inputBusArray }
    public override var outputBusses: AUAudioUnitBusArray { outputBusArray }

    public override var channelCapabilities: [NSNumber]? { [2, 2] }

    public override func allocateRenderResources() throws {
        guard inputBus.format.channelCount == outputBus.format.channelCount else {
            throw NSError(domain: NSOSStatusErrorDomain,
                          code: Int(kAudioUnitErr_FormatNotSupported), userInfo: nil)
        }
        try super.allocateRenderResources()
        guard let buffer = AVAudioPCMBuffer(pcmFormat: inputBus.format,
                                            frameCapacity: maximumFramesToRender) else {
            throw NSError(domain: NSOSStatusErrorDomain,
                          code: Int(kAudioUnitErr_FailedInitialization), userInfo: nil)
        }
        buffer.frameLength = maximumFramesToRender
        pullBuffer = buffer
    }

    public override func deallocateRenderResources() {
        pullBuffer = nil
        super.deallocateRenderResources()
    }

    public override var internalRenderBlock: AUInternalRenderBlock {
        return { [unowned self] actionFlags, timestamp, frameCount, _, outputData, _, pullInputBlock in
            guard let pull = pullInputBlock, let buffer = self.pullBuffer else {
                return kAudioUnitErr_NoConnection
            }
            let inList = buffer.mutableAudioBufferList
            let inBuffers = UnsafeMutableAudioBufferListPointer(inList)
            let bytes = frameCount * UInt32(MemoryLayout<Float>.size)
            for i in 0..<inBuffers.count { inBuffers[i].mDataByteSize = bytes }

            let status = pull(actionFlags, timestamp, frameCount, 0, inList)
            if status != noErr { return status }

            let outBuffers = UnsafeMutableAudioBufferListPointer(outputData)
            for i in 0..<min(outBuffers.count, inBuffers.count) {
                outBuffers[i].mDataByteSize = bytes
                if let dst = outBuffers[i].mData, let src = inBuffers[i].mData {
                    memcpy(dst, src, Int(bytes))
                } else {
                    outBuffers[i].mData = inBuffers[i].mData
                }
            }
            return noErr
        }
    }
}
