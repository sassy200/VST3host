import AudioToolbox

/// IDs shared by the host app and the AUv3 extension.
/// They must match the AudioComponents entry in project.yml.
public enum HostComponent {
    public static func fourCC(_ s: String) -> OSType {
        s.utf8.reduce(OSType(0)) { ($0 << 8) | OSType($1) }
    }

    public static let type: OSType = kAudioUnitType_Effect
    public static let subtype: OSType = fourCC("vhst")
    public static let manufacturer: OSType = fourCC("Vst3")

    public static var description: AudioComponentDescription {
        AudioComponentDescription(
            componentType: type,
            componentSubType: subtype,
            componentManufacturer: manufacturer,
            componentFlags: 0,
            componentFlagsMask: 0)
    }
}
